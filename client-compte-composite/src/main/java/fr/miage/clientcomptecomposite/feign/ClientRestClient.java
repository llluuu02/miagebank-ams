package fr.miage.clientcomptecomposite.feign;

import fr.miage.clientcomptecomposite.dto.ClientDTO;
import fr.miage.clientcomptecomposite.dto.CompteDTO;
import org.springframework.cloud.openfeign.FeignClient;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;

import java.util.List;

// On utilise le nom exact du service tel qu'il apparaît dans Eureka !
@FeignClient(name = "client-service")
public interface ClientRestClient {

    // On copie l'URL exacte du contrôleur de client-service
    @GetMapping("/clients/{id}")
    ClientDTO getClientById(@PathVariable("id") Long id);
}
