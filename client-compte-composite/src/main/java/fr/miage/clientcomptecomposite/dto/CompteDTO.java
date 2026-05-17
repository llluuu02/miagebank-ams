package fr.miage.clientcomptecomposite.dto;

import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
public class CompteDTO {
    private String id;
    private Double solde;
    private Boolean decouvertAutorise;
    private Long clientId;
}