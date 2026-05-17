package fr.miage.clientservice.repository;

import fr.miage.clientservice.entity.Client;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

@Repository
public interface ClientRepository extends JpaRepository<Client, Long> {
    // Les méthodes de base (save, findById, findAll, etc.) sont déjà incluses
}