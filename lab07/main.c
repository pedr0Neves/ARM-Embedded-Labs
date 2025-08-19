extern void _main(void);
extern int _putc(int c);

int main(int* vec,int tam) {
    int aux, k, aux_vec[tam],b;
    for (int i = 0; i < tam; i++) {
    	k = 1;
    	aux_vec[i] = 0;
     	for(int j = 0; j < 8; j++) {
     	    b = 4*j;
     	    aux = (vec[i]>>b);
     	    aux &= 0x0000000f;
     	    if(aux == 13) {
     	    	aux_vec[i] = - aux_vec[i];
     	    }
     	    else if(aux == 15) {
     	    	break;
     	    }
     	    else {
     	        aux *= k;
     	        aux_vec[i] += aux;
     	        k *= 10;
     	    }
     	}
    }

    int i, key_1, key_2;
    for (int j = 1; j < tam ; j++) {
        key_1 = aux_vec[j];
        key_2 = vec[j];
        i = j-1;
        while(i >= 0 && aux_vec[i] > key_1) { 
            aux_vec[i+1] = aux_vec[i];
            vec[i+1] = vec[i];
            i--;
        }
        aux_vec[i+1] = key_1;
        vec[i+1] = key_2;
    }
    
    return 0;
}
