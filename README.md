# FitAgenda - Sistema de Agendamento de Academia
React + Vite, React Router, TanStack Query, Supabase Auth e PostgreSQL. Sem vari�veis do Supabase, a aplica��o inicia em modo demonstra��o persistido no navegador.

## Executar imediatamente em modo demonstra��o
1. Execute `npm install` e depois `npm run dev`.
2. Abra o endere�o exibido pelo Vite.
3. Use os bot�es da tela de login ou as contas `admin@fitagenda.local` e `aluno@fitagenda.local`, ambas com senha `123456`.

O modo demonstra��o permite validar navega��o, cadastros, reservas e cancelamentos sem criar um projeto remoto. Os dados ficam somente no `localStorage` do navegador.

## Configura��o (projeto Supabase novo)
1. Crie um projeto em https://supabase.com/dashboard. No SQL Editor execute integralmente `supabase/schema.sql` uma vez, depois `supabase/seed.sql` para criar aulas de exemplo.
2. Em Authentication > Users crie duas contas com e-mails e senhas pr�prios, confirmando os e-mails. O trigger cria perfis de aluno. No SQL Editor promova somente a conta administrativa, substituindo o e-mail:
```sql
update public.perfis set perfil='admin' where user_id=(select id from auth.users where email='EMAIL_DO_ADMIN');
```
3. Copie `.env.example` para `.env.local` e preencha a URL do projeto e a chave p�blica anon/publishable (nunca service_role).
4. Execute `npm install`, `npm run dev` e `npm run build`. Entre com as duas contas separadamente. Quando as vari�veis estiverem presentes, o modo Supabase � selecionado automaticamente.
5. Publique no GitHub sem `.env.local`, importe na Vercel, configure as mesmas vari�veis de ambiente e publique. O arquivo vercel.json permite acesso direto �s rotas.

## Arquitetura
```text
src/
  main.jsx                 # entrada do React, Router e QueryClient
  App.jsx                  # composi��o das rotas e telas da aplica��o
  components/ui.jsx        # componentes visuais reutiliz�veis
  context/AppContext.jsx   # Context API e hook useApp
  lib/supabase.js          # cliente Supabase e modo demonstra��o
  style.css                # layout responsivo
supabase/
  schema.sql               # tabelas, RLS, triggers e RPCs
  seed.sql                 # dados iniciais de exemplo
```

O perfil vem da tabela `perfis`, n�o apenas de metadados edit�veis. RLS protege as tabelas; RPCs reservam e cancelam com valida��o no servidor. A reserva bloqueia a linha do hor�rio durante a transa��o, verifica capacidade, modalidade, data e duplicidade. TanStack Query invalida os dados ap�s muta��es.

## Homologa��o obrigat�ria (ainda n�o executada em ambiente real)
- Admin: criar, editar e excluir modalidade, treino e hor�rio sem v�nculos; conferir persist�ncia ap�s recarregar.
- Aluno: reservar hor�rio futuro, cancelar, conferir ocupa��o e hist�rico; testar duplicidade e �ltima vaga com duas contas.
- Aluno: tentar inserir modalidade, alterar perfil e consultar reservas alheias pela API autenticada; opera��es devem ser negadas ou retornar zero linhas. Tentar inserir reserva diretamente: deve falhar. RPC de cancelamento alheio deve falhar.
- Verificar logout, rota administrativa com aluno, loading, erro de rede, sucesso, tela m�vel e links publicados.
- Preencher ENTREGA.txt com links reais e gravar v�deo n�o listado. N�o incluir node_modules nem credenciais.

O build depende da instala��o das depend�ncias com `npm install`. O modo Supabase ainda exige executar o schema, o seed e a homologa��o em um projeto remoto pr�prio.


