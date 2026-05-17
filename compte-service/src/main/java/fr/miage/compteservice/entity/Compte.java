package fr.miage.compteservice.entity;

import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.mapping.Document;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

@Document(collection = "comptes")
@Data @NoArgsConstructor @AllArgsConstructor
public class Compte {
    @Id
    private String idCompte; // Adapté en String pour MongoDB

    private double solde;
    private boolean actif;

    // Référence vers le micro-service Client
    private String idClient;
}