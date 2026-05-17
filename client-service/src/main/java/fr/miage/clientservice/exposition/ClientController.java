package fr.miage.clientservice.exposition;

import fr.miage.clientservice.entity.Client;
import fr.miage.clientservice.service.ClientService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/clients") // Endpoint de base pour les clients
public class ClientController {

    @Autowired
    private ClientService clientService;

    // POST /clients (Créer un client)
    @PostMapping
    public ResponseEntity<Client> creerClient(@RequestBody Client client) {
        Client nouveauClient = clientService.creerClient(client);
        return new ResponseEntity<>(nouveauClient, HttpStatus.CREATED); // Retourne 201 Created
    }

    // GET /clients/{id} (Récupérer un client)
    @GetMapping("/{id}")
    public ResponseEntity<Client> getClient(@PathVariable Long id) {
        return clientService.getClient(id)
                .map(client -> new ResponseEntity<>(client, HttpStatus.OK)) // Retourne 200 OK si trouvé
                .orElse(new ResponseEntity<>(HttpStatus.NOT_FOUND)); // Retourne 404 Not Found si inexistant
    }
}