import React, { useEffect } from 'react';
import { AlertCircle, CheckCircle2, Plus, Search, TrendingUp, X } from 'lucide-react';
import { useApp } from '../context/AppContext';

export function Toast(){const {notice}=useApp();return notice&&<div className={'toast '+(notice.type==='error'?'error':'')}>
{notice.type==='error'?<AlertCircle size={18}/>:<CheckCircle2 size={18}/>} {notice.message}</div>}

export function Head({eyebrow,title,description,action,icon:Icon=Plus}){return <div className="page-head"><div><div className="eyebrow">{eyebrow}</div><h1>{title}</h1><p>{description}</p></div>{action&&<button className="btn primary" onClick={action.onClick}><Icon size={18}/>{action.label}</button>}</div>}

export function Status({children,type='green'}){return <span className={'status '+type}><span/> {children}</span>}

export function Stats({icon:Icon,label,value,change,tone='green'}){return <div className="stat-card"><div className="stat-top"><span className={'stat-icon '+tone}><Icon size={20}/></span><span className="stat-period">Últimos 30 dias</span></div><div className="stat-value">{value}</div><div className="stat-label">{label}</div><div className="stat-bottom"><TrendingUp size={14}/>{change} <span>em relação ao período anterior</span></div></div>}

export function Toolbar({search,setSearch,placeholder='Buscar...',right}){return <div className="toolbar"><div className="search-box"><Search size={18}/><input placeholder={placeholder} value={search} onChange={e=>setSearch(e.target.value)}/></div>{right}</div>}

export function Empty({title='Nenhum registro encontrado',desc='Tente ajustar os filtros ou cadastrar um novo item.'}){return <div className="empty"><Search size={34}/><h3>{title}</h3><p>{desc}</p></div>}

export function Modal({title,description,onClose,children}){useEffect(()=>{const cb=e=>{if(e.key==='Escape')onClose()};window.addEventListener('keydown',cb);return()=>window.removeEventListener('keydown',cb)},[onClose]);return <div className="modal-backdrop" onMouseDown={e=>{if(e.target===e.currentTarget)onClose()}}><div className="modal"><div className="modal-head"><div><h2>{title}</h2><p>{description}</p></div><button onClick={onClose}><X size={22}/></button></div>{children}</div></div>}
