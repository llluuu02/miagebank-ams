package fr.miage.clientcomptecomposite;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.cloud.openfeign.EnableFeignClients;

@SpringBootApplication
@EnableFeignClients
public class ClientCompteCompositeApplication {

    public static void main(String[] args) {
        SpringApplication.run(ClientCompteCompositeApplication.class, args);
    }

}
