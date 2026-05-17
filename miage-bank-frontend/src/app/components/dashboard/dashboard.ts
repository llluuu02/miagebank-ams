import { Component, OnInit } from '@angular/core';
import { CommonModule } from '@angular/common';
import { ActivatedRoute, Router } from '@angular/router';
import { ApiService } from '../../services/api';

@Component({
  selector: 'app-dashboard',
  standalone: true,
  imports: [CommonModule],
  templateUrl: './dashboard.html',
  styleUrls: ['./dashboard.css']
})
export class DashboardComponent implements OnInit {
  clientComplet: any = null;
  erreur: string = '';

  constructor(
    private route: ActivatedRoute,
    private router: Router,
    private apiService: ApiService
  ) {}

  ngOnInit() {
    // 1. On récupère l'ID dans l'URL
    const idStr = this.route.snapshot.paramMap.get('id');
    if (idStr) {
      const id = Number(idStr);
      // 2. On appelle notre micro-service composite !
      this.apiService.getClientComplet(id).subscribe({
        next: (data) => this.clientComplet = data,
        error: (err) => this.erreur = "Impossible de charger vos données bancaires."
      });
    }
  }

  deconnexion() {
    this.router.navigate(['/login']);
  }
}
