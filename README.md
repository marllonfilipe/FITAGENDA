# FitAgenda — Sistema de Agendamento de Academia
React + Vite, React Router, TanStack Query, Supabase Auth e PostgreSQL. Sem variáveis do Supabase, a aplicação inicia em modo demonstração persistido no navegador.

## Executar imediatamente em modo demonstração
1. Execute `npm install` e depois `npm run dev`.
2. Abra o endereço exibido pelo Vite.
3. Use os botões da tela de login ou as contas `admin@fitagenda.local` e `aluno@fitagenda.local`, ambas com senha `123456`.

O modo demonstração permite validar navegação, cadastros, reservas e cancelamentos sem criar um projeto remoto. Os dados ficam somente no `localStorage` do navegador.

## Configuração (projeto Supabase novo)
1. Crie um projeto em https://supabase.com/dashboard. No SQL Editor execute integralmente `supabase/schema.sql` uma vez, depois `supabase/seed.sql` para criar aulas de exemplo.
2. Em Authentication > Users crie duas contas com e-mails e senhas próprios, confirmando os e-mails. O trigger cria perfis de aluno. No SQL Editor promova somente a conta administrativa, substituindo o e-mail:
```sql
update public.perfis set perfil='admin' where user_id=(select id from auth.users where email='EMAIL_DO_ADMIN');
```
3. Copie `.env.example` para `.env.local` e preencha a URL do projeto e a chave pública anon/publishable (nunca service_role).
4. Execute `npm install`, `npm run dev` e `npm run build`. Entre com as duas contas separadamente. Quando as variáveis estiverem presentes, o modo Supabase é selecionado automaticamente.
5. Publique no GitHub sem `.env.local`, importe na Vercel, configure as mesmas variáveis de ambiente e publique. O arquivo vercel.json permite acesso direto às rotas.

## Arquitetura
```text
src/
  main.jsx                 # entrada do React, Router e QueryClient
  App.jsx                  # composição das rotas e telas da aplicação
  components/ui.jsx        # componentes visuais reutilizáveis
  context/AppContext.jsx   # Context API e hook useApp
  lib/supabase.js          # cliente Supabase e modo demonstração
  style.css                # layout responsivo
supabase/
  schema.sql               # tabelas, RLS, triggers e RPCs
  seed.sql                 # dados iniciais de exemplo
```

O perfil vem da tabela `perfis`, não apenas de metadados editáveis. RLS protege as tabelas; RPCs reservam e cancelam com validação no servidor. A reserva bloqueia a linha do horário durante a transação, verifica capacidade, modalidade, data e duplicidade. TanStack Query invalida os dados após mutações.

## Homologação obrigatória (ainda não executada em ambiente real)
- Admin: criar, editar e excluir modalidade, treino e horário sem vínculos; conferir persistência após recarregar.
- Aluno: reservar horário futuro, cancelar, conferir ocupação e histórico; testar duplicidade e última vaga com duas contas.
- Aluno: tentar inserir modalidade, alterar perfil e consultar reservas alheias pela API autenticada; operações devem ser negadas ou retornar zero linhas. Tentar inserir reserva diretamente: deve falhar. RPC de cancelamento alheio deve falhar.
- Verificar logout, rota administrativa com aluno, loading, erro de rede, sucesso, tela móvel e links publicados.
- Preencher ENTREGA.txt com links reais e gravar vídeo não listado. Não incluir node_modules nem credenciais.

O build depende da instalação das dependências com `npm install`. O modo Supabase ainda exige executar o schema, o seed e a homologação em um projeto remoto próprio.

