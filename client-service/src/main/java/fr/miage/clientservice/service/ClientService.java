package fr.miage.clientservice.service;

import fr.miage.clientservice.entity.Client;
import fr.miage.clientservice.repository.ClientRepository;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import java.util.Optional;

@Service
public class ClientService {

    @Autowired
    private ClientRepository clientRepository;

    // Correspond au diagramme de séquence "Creer Client"
    public Client creerClient(Client client) {
        // Enregistre le client dans MongoDB
        return clientRepository.save(client);
    }

    // Correspond au diagramme de séquence "Recup Client"
    public Optional<Client> getClient(Long idClient) {
        // Cherche le client par son ID
        return clientRepository.findById(idClient);
    }
}