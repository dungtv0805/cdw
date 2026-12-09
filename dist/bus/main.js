import { createRequire as __cdwCreateRequire } from 'node:module'; const require = __cdwCreateRequire(import.meta.url);
import{a as r}from"../chunk-TR435PTW.js";import{F as o,H as s,s as e}from"../chunk-FM63QR34.js";import"../chunk-IS3TQ5GC.js";import{join as n}from"node:path";var t=process.env.DW_HOME??n(process.cwd(),".dw"),c=s(new e({home:t,mainWrites:!1}));await c.connect(new r);process.stderr.write(`workflow-bus ${o} connected, DW_HOME=${t}
`);
