1- roda o run_all_script do modelo oltp
2- roda o run_all_script_olap do modelo olap
3- faca os testes no testes.sql (eu coloquei só um testes, mas facam mais)

usem o testes.sql para nao poluir os codigos, é so dar use no banco que voce vai usar antes de fazer o codigo

os scripts estão comentados em algumas partes, mostrando oq algumas partes em especificos faz

tentem rodar o maximo que conseguirem e facam quantos testes conseguirem

O ETL apaga os dados do DW e recarrega tudo do zero (Truncate) para evitar
duplicidade durante os nossos testes.
