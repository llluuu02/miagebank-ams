package fr.miage.clientcomptecomposite.exposition;

import fr.miage.clientcomptecomposite.dto.ClientDTO;
import fr.miage.clientcomptecomposite.dto.CompteDTO;
import fr.miage.clientcomptecomposite.feign.ClientRestClient;
import fr.miage.clientcomptecomposite.feign.CompteRestClient;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api-composite")
public class ClientCompteController {

    @Autowired
    private ClientRestClient clientRestClient;

    @Autowired
    private CompteRestClient compteRestClient;

    // SCÉNARIO : Ouvrir un compte SEULEMENT SI le client existe
    @PostMapping("/nouveau-compte/{clientId}")
    public ResponseEntity<?> ouvrirCompteSecurise(@PathVariable Long clientId) {
        try {
            // 1. On interroge le micro-service Client
            ClientDTO client = clientRestClient.getClientById(clientId);

            // 2. Si Feign n'a pas déclenché d'erreur, le client existe !
            // On peut donc demander au micro-service Compte de créer le compte.
            CompteDTO nouveauCompte = compteRestClient.ouvrirCompte(clientId);

            return ResponseEntity.ok(nouveauCompte);

        } catch (Exception e) {
            // Si le client n'existe pas (404), Feign lève une exception qu'on attrape ici
            return ResponseEntity.badRequest().body("Impossible d'ouvrir le compte : le client " + clientId + " n'existe pas ou un service est injoignable.");
        }
    }

    @GetMapping("/client-complet/{id}")
    public ResponseEntity<?> getClientComplet(@PathVariable Long id) {
        try {
            // 1. On interroge le micro-service Client (Ça, ça marche !)
            ClientDTO client = clientRestClient.getClientById(id);

            List<CompteDTO> comptes;
            try {
                // 2. On essaie de récupérer les comptes
                // C'est ICI que ça plantait à cause du 404 de compte-service
                comptes = compteRestClient.getComptesByClientId(id);
            } catch (Exception e) {
                // Si Feign lève une erreur (ex: 404 pas de comptes), on l'étouffe
                // et on initialise simplement une liste vide. Le dashboard s'affichera !
                comptes = List.of();
            }

            // 3. On assemble le DTO final
            Map<String, Object> reponse = new HashMap<>();
            reponse.put("idClient", id);
            reponse.put("nom", client.getNom());
            reponse.put("prenom", client.getPrenom());
            reponse.put("comptes", comptes);

            return ResponseEntity.ok(reponse);

        } catch (Exception e) {
            e.printStackTrace();
            return ResponseEntity.status(404).body("Client introuvable ou service injoignable.");
        }
    }
}