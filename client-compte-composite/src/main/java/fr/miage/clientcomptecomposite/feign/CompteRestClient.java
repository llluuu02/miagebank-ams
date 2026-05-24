package fr.miage.clientcomptecomposite.feign;

import fr.miage.clientcomptecomposite.dto.CompteDTO;
import org.springframework.cloud.openfeign.FeignClient;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;

import java.util.List;

@FeignClient(name = "compte-service")
public interface CompteRestClient {

    @PostMapping("/comptes")
    CompteDTO ouvrirCompte(@RequestBody Long clientId);

    @GetMapping("/comptes/client/{clientId}")
    List<CompteDTO> getComptesByClientId(@PathVariable("clientId") Long clientId);
}