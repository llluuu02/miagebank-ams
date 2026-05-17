package fr.miage.compteservice.repository;

import fr.miage.compteservice.entity.Compte;
import org.springframework.data.mongodb.repository.MongoRepository;
import org.springframework.stereotype.Repository;
import java.util.List;

@Repository
public interface CompteRepository extends MongoRepository<Compte, String> {
    List<Compte> findAllByIdClient(String idClient);
}