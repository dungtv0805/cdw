import { createRequire as __cdwCreateRequire } from 'node:module'; const require = __cdwCreateRequire(import.meta.url);
import{a as r}from"../chunk-PFMH6UMY.js";import{J as o,L as s,t as e}from"../chunk-ECUKLIVL.js";import"../chunk-IS3TQ5GC.js";import{join as n}from"node:path";var t=process.env.DW_HOME??n(process.cwd(),".dw"),c=s(new e({home:t,mainWrites:!1}));await c.connect(new r);process.stderr.write(`workflow-bus ${o} connected, DW_HOME=${t}
`);
