package fr.miage.clientservice.entity;

import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import lombok.AllArgsConstructor;
import lombok.NoArgsConstructor;

@Entity
@NoArgsConstructor
@AllArgsConstructor
public class Client {

    @jakarta.persistence.Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long idClient; // <--- GARDE BIEN CE NOM EN TÊTE

    private String nom;
    private String prenom;
    private String adresse;
    private String telephone;

    // --- GÉNÈRE TES GETTERS/SETTERS ICI ---
    // Dans IntelliJ : Alt+Inser (ou Clic droit -> Generate) -> Getter and Setter -> Sélectionne tout
    public Long getIdClient() { return idClient; }
    public void setIdClient(Long idClient) { this.idClient = idClient; }

    public String getNom() { return nom; }
    public void setNom(String nom) { this.nom = nom; }
    // ... (Fais pareil pour prenom, adresse, telephone)
}