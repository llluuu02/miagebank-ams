import { Component, OnInit, ChangeDetectorRef } from '@angular/core';
import { CommonModule } from '@angular/common';
import { ActivatedRoute, Router } from '@angular/router';
import { ApiService } from '../../services/api';

@Component({
  selector: 'app-dashboard',
  standalone: true,
  imports: [CommonModule],
  templateUrl: './dashboard.html',
  styleUrls: ['./dashboard.css'],
})
export class DashboardComponent implements OnInit {
  clientComplet: any = null;
  erreur: string = '';

  constructor(
    private route: ActivatedRoute,
    private router: Router,
    private apiService: ApiService,
    private cdr: ChangeDetectorRef,
  ) {}

  ngOnInit() {
    const idStr = this.route.snapshot.paramMap.get('id');
    console.log("1. Le composant Dashboard s'initialise pour l'ID :", idStr); // <-- AJOUT

    if (idStr) {
      const id = Number(idStr);
      this.apiService.getClientComplet(id).subscribe({
        next: (data) => {
          console.log('2. Données reçues du backend :', data); // <-- AJOUT
          this.clientComplet = data;
          this.cdr.detectChanges();
        },
        error: (err) => {
          console.error('Erreur API :', err); // <-- AJOUT
          this.erreur = 'Impossible de charger vos données bancaires.';
          this.cdr.detectChanges();
        },
      });
    }
  }

  deconnexion() {
    this.router.navigate(['/login']);
  }
}
