package fr.miage.compteservice.service;

import fr.miage.compteservice.entity.Compte;
import fr.miage.compteservice.repository.CompteRepository;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import java.util.Optional;

@Service
public class CompteService {

    @Autowired
    private CompteRepository compteRepository;

    public Compte ouvrirCompte(Long idClient) {
        String clientIdString = String.valueOf(idClient);
        Compte compte = new Compte(null, 0.0, true, clientIdString);
        return compteRepository.save(compte);
    }

    public Optional<Compte> consulter(String idCompte) {
        return compteRepository.findById(idCompte);
    }

    public Compte crediter(String idCompte, double montant) {
        if (montant <= 0) throw new IllegalArgumentException("MontantIncorrect");

        Compte compte = compteRepository.findById(idCompte)
                .orElseThrow(() -> new RuntimeException("CompteInconnu"));

        compte.setSolde(compte.getSolde() + montant);
        return compteRepository.save(compte);
    }

    public Compte debiter(String idCompte, double montant) {
        if (montant <= 0) throw new IllegalArgumentException("MontantIncorrect");

        Compte compte = compteRepository.findById(idCompte)
                .orElseThrow(() -> new RuntimeException("CompteInconnu"));

        if (compte.getSolde() - montant < 0) {
            throw new IllegalArgumentException("FondsInsuffisantsException");
        }

        compte.setSolde(compte.getSolde() - montant);
        return compteRepository.save(compte);
    }

    public Compte fermerCompte(String idCompte) {
        Compte compte = compteRepository.findById(idCompte)
                .orElseThrow(() -> new RuntimeException("CompteInconnu"));

        if (compte.getSolde() != 0) {
            throw new IllegalArgumentException("MontantIncorrect : le solde doit être à 0 pour fermer le compte");
        }

        compte.setActif(false);
        return compteRepository.save(compte);
    }

    public Compte virer(String idCompteOrigine, String idCompteDestination, Double montant) {
        if (montant == null || montant <= 0) {
            throw new IllegalArgumentException("Montant incorrect : le virement doit être positif.");
        }

        // Étape 1 : On débite le compte d'origine
        // (La méthode debiter va automatiquement vérifier si le solde est suffisant)
        Compte compteOrigine = debiter(idCompteOrigine, montant);

        // Étape 2 : On crédite le compte de destination
        crediter(idCompteDestination, montant);

        // Étape 3 : On retourne le compte d'origine avec son nouveau solde
        return compteOrigine;
    }
}