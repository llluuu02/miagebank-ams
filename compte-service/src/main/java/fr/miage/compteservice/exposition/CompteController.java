package fr.miage.compteservice.exposition;

import fr.miage.compteservice.entity.Compte;
import fr.miage.compteservice.service.CompteService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/comptes")
public class CompteController {

    @Autowired
    private CompteService compteService;

    @PostMapping
    public ResponseEntity<Compte> ouvrirCompte(@RequestBody Long clientId) {
        Compte nouveauCompte = compteService.ouvrirCompte(clientId);
        return new ResponseEntity<>(nouveauCompte, HttpStatus.CREATED); // 201 Created
    }

    @GetMapping("/{id}")
    public ResponseEntity<Compte> consulter(@PathVariable String id) {
        return compteService.consulter(id)
                .map(ResponseEntity::ok)
                .orElse(ResponseEntity.notFound().build());
    }

    @PutMapping("/operations/{id}")
    public ResponseEntity<?> operation(@PathVariable String id,
                                       @RequestParam Integer type,
                                       @RequestParam(required = false) Double montant) {
        try {
            Compte compte;
            if (type == 1) { // 1 = CREDIT
                compte = compteService.crediter(id, montant);
            } else if (type == 2) { // 2 = DEBIT
                compte = compteService.debiter(id, montant);
            } else if (type == 3) { // 3 = FERMETURE
                compte = compteService.fermerCompte(id);
            } else {
                return ResponseEntity.badRequest().body("Type d'opération inconnu");
            }
            return ResponseEntity.ok(compte);
        } catch (IllegalArgumentException e) {
            return ResponseEntity.badRequest().body(e.getMessage());
        } catch (RuntimeException e) {
            return ResponseEntity.status(404).body(e.getMessage());
        }
    }

    @PutMapping("/operations/{compteId1}/{compteId2}")
    public ResponseEntity<?> virer(@PathVariable String compteId1,
                                   @PathVariable String compteId2,
                                   @RequestParam Double montant) {
        try {
            Compte cpt1 = compteService.virer(compteId1, compteId2, montant);
            return ResponseEntity.ok(cpt1);
        } catch (IllegalArgumentException e) {
            return ResponseEntity.badRequest().body(e.getMessage());
        } catch (RuntimeException e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND).body(e.getMessage());
        }
    }
}
