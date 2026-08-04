# read_file — app/page.tsx

_captured 2026-08-04T09:29:02.149Z_

app/page.tsx [1-294 of 294]
1: 'use client'
2: 
3: import { useEffect, useRef, useState, useCallback } from 'react'
4: 
5: const GRAVITY = 0.5
6: const JUMP_VELOCITY = -7
7: const PIPE_SPEED = 2
8: const PIPE_WIDTH = 60
9: const PIPE_GAP = 140
10: const PIPE_SPAWN_INTERVAL = 90
11: const BIRD_SIZE = 30
12: const GROUND_HEIGHT = 80
13: 
14: type GameState = 'idle' | 'playing' | 'dead'
15: 
16: interface Bird {
17:   y: number
18:   velocity: number
19: }
20: 
21: interface Pipe {
22:   x: number
23:   topHeight: number
24:   scored: boolean
25: }
26: 
27: export default function FlappyBird() {
28:   const canvasRef = useRef<HTMLCanvasElement>(null)
29:   const birdRef = useRef<Bird>({ y: 0, velocity: 0 })
30:   const pipesRef = useRef<Pipe[]>([])
31:   const frameRef = useRef(0)
32:   const scoreRef = useRef(0)
33:   const stateRef = useRef<GameState>('idle')
34:   const animRef = useRef<number>(0)
35:   const canvasWRef = useRef(400)
36:   const canvasHRef = useRef(600)
37: 
38:   const [score, setScore] = useState(0)
39:   const [highScore, setHighScore] = useState(0)
40:   const [gameState, setGameState] = useState<GameState>('idle')
41: 
42:   const reset = useCallback(() => {
43:     const h = canvasHRef.current
44:     birdRef.current = { y: h / 2 - BIRD_SIZE / 2, velocity: 0 }
45:     pipesRef.current = []
46:     frameRef.current = 0
47:     scoreRef.current = 0
48:     stateRef.current = 'idle'
49:     setScore(0)
50:     setGameState('idle')
51:   }, [])
52: 
53:   useEffect(() => {
54:     const stored = localStorage.getItem('flappy-high')
55:     if (stored) setHighScore(parseInt(stored, 10))
56:   }, [])
57: 
58:   useEffect(() => {
59:     const canvas = canvasRef.current
60:     if (!canvas) return
61:     const ctx = canvas.getContext('2d')
62:     if (!ctx) return
63: 
64:     const resize = () => {
65:       const maxW = Math.min(window.innerWidth - 32, 500)
66:       const maxH = Math.min(window.innerHeight - 160, 700)
67:       const ratio = maxW / maxH > 2 / 3 ? 2 / 3 : maxW / maxH
68:       canvas.width = maxH * ratio
69:       canvas.height = maxH
70:       canvasWRef.current = canvas.width
71:       canvasHRef.current = canvas.height
72:       if (stateRef.current === 'idle') {
73:         birdRef.current.y = canvas.height / 2 - BIRD_SIZE / 2
74:       }
75:     }
76: 
77:     resize()
78:     window.addEventListener('resize', resize)
79: 
80:     const drawBird = (y: number) => {
81:       const x = 60
82:       ctx.fillStyle = '#facc15'
83:       ctx.beginPath()
84:       ctx.arc(x + BIRD_SIZE / 2, y + BIRD_SIZE / 2, BIRD_SIZE / 2, 0, Math.PI * 2)
85:       ctx.fill()
86:       ctx.fillStyle = '#f97316'
87:       ctx.beginPath()
88:       ctx.arc(x + BIRD_SIZE * 0.65, y + BIRD_SIZE * 0.35, 5, 0, Math.PI * 2)
89:       ctx.fill()
90:       ctx.fillStyle = '#000'
91:       ctx.beginPath()
92:       ctx.arc(x + BIRD_SIZE * 0.7, y + BIRD_SIZE * 0.3, 2, 0, Math.PI * 2)
93:       ctx.fill()
94:     }
95: 
96:     const drawPipe = (pipe: Pipe) => {
97:       const h = canvasHRef.current
98:       const groundY = h - GROUND_HEIGHT
99:       const grad = ctx.createLinearGradient(pipe.x, 0, pipe.x + PIPE_WIDTH, 0)
100:       grad.addColorStop(0, '#22c55e')
101:       grad.addColorStop(1, '#166534')
102:       ctx.fillStyle = grad
103:       ctx.fillRect(pipe.x, 0, PIPE_WIDTH, pipe.topHeight)
104:       ctx.fillStyle = '#15803d'
105:       ctx.fillRect(pipe.x - 4, pipe.topHeight - 30, PIPE_WIDTH + 8, 30)
106: 
107:       const bottomPipeTop = pipe.topHeight + PIPE_GAP
108:       ctx.fillStyle = grad
109:       ctx.fillRect(pipe.x, bottomPipeTop, PIPE_WIDTH, groundY - bottomPipeTop)
110:       ctx.fillStyle = '#15803d'
111:       ctx.fillRect(pipe.x - 4, bottomPipeTop, PIPE_WIDTH + 8, 30)
112:     }
113: 
114:     const drawGround = () => {
115:       const h = canvasHRef.current
116:       const groundY = h - GROUND_HEIGHT
117:       ctx.fillStyle = '#92400e'
118:       ctx.fillRect(0, groundY, canvas.width, GROUND_HEIGHT)
119:       ctx.fillStyle = '#65a30d'
120:       ctx.fillRect(0, groundY, canvas.width, 6)
121:       ctx.fillStyle = '#a3e635'
122:       ctx.fillRect(0, groundY + 2, canvas.width, 2)
123:     }
124: 
125:     const detectCollision = (bird: Bird, pipes: Pipe[]) => {
126:       const h = canvasHRef.current
127:       const groundY = h - GROUND_HEIGHT
128:       const bx = 60
129:       const by = bird.y
130:       const bRight = bx + BIRD_SIZE
131:       const bBottom = by + BIRD_SIZE
132: 
133:       if (bBottom >= groundY || by <= 0) return true
134: 
135:       for (const pipe of pipes) {
136:         if (
137:           bRight > pipe.x &&
138:           bx < pipe.x + PIPE_WIDTH
139:         ) {
140:           if (by < pipe.topHeight || bBottom > pipe.topHeight + PIPE_GAP) {
141:             return true
142:           }
143:         }
144:       }
145:       return false
146:     }
147: 
148:     const loop = () => {
149:       const w = canvasWRef.current
150:       const h = canvasHRef.current
151:       const groundY = h - GROUND_HEIGHT
152:       ctx.clearRect(0, 0, w, h)
153: 
154:       ctx.fillStyle = '#87CEEB'
155:       ctx.fillRect(0, 0, w, h)
156: 
157:       if (stateRef.current === 'playing') {
158:         const bird = birdRef.current
159:         bird.velocity += GRAVITY
160:         bird.y += bird.velocity
161: 
162:         frameRef.current++
163:         if (frameRef.current % PIPE_SPAWN_INTERVAL === 0) {
164:           const minH = 40
165:           const maxH = groundY - PIPE_GAP - 40
166:           const topHeight = Math.floor(Math.random() * (maxH - minH)) + minH
167:           pipesRef.current.push({ x: w, topHeight, scored: false })
168:         }
169: 
170:         for (let i = pipesRef.current.length - 1; i >= 0; i--) {
171:           pipesRef.current[i].x -= PIPE_SPEED
172:           if (pipesRef.current[i].x + PIPE_WIDTH < 0) {
173:             pipesRef.current.splice(i, 1)
174:           }
175:         }
176: 
177:         for (const pipe of pipesRef.current) {
178:           if (!pipe.scored && pipe.x + PIPE_WIDTH < 60) {
179:             pipe.scored = true
180:             scoreRef.current++
181:             setScore(scoreRef.current)
182:           }
183:         }
184: 
185:         if (detectCollision(bird, pipesRef.current)) {
186:           stateRef.current = 'dead'
187:           setGameState('dead')
188:           if (scoreRef.current > highScore) {
189:             setHighScore(scoreRef.current)
190:             localStorage.setItem('flappy-high', scoreRef.current.toString())
191:           }
192:         }
193:       }
194: 
195:       pipesRef.current.forEach(drawPipe)
196:       drawGround()
197: 
198:       const bird = birdRef.current
199:       const rotation = stateRef.current === 'playing'
200:         ? Math.min(Math.max(bird.velocity * 0.08, -0.5), 0.8)
201:         : 0
202:       ctx.save()
203:       ctx.translate(60 + BIRD_SIZE / 2, bird.y + BIRD_SIZE / 2)
204:       ctx.rotate(rotation)
205:       ctx.translate(-(60 + BIRD_SIZE / 2), -(bird.y + BIRD_SIZE / 2))
206:       drawBird(bird.y)
207:       ctx.restore()
208: 
209:       ctx.fillStyle = '#fff'
210:       ctx.font = 'bold 32px monospace'
211:       ctx.textAlign = 'center'
212:       ctx.strokeStyle = '#000'
213:       ctx.lineWidth = 3
214:       ctx.strokeText(`${scoreRef.current}`, w / 2, 48)
215:       ctx.fillText(`${scoreRef.current}`, w / 2, 48)
216: 
217:       if (stateRef.current === 'idle') {
218:         ctx.fillStyle = 'rgba(0,0,0,0.4)'
219:         ctx.fillRect(0, 0, w, h / 2)
220:         ctx.fillStyle = '#fff'
221:         ctx.font = 'bold 28px monospace'
222:         ctx.textAlign = 'center'
223:         ctx.fillText('FLAPPY BIRD', w / 2, h / 2 - 20)
224:         ctx.font = '16px monospace'
225:         ctx.fillText('Tap or press Space to start', w / 2, h / 2 + 40)
226:       }
227: 
228:       if (stateRef.current === 'dead') {
229:         ctx.fillStyle = 'rgba(0,0,0,0.5)'
230:         ctx.fillRect(0, 0, w, h)
231:         ctx.fillStyle = '#f87171'
232:         ctx.font = 'bold 32px monospace'
233:         ctx.textAlign = 'center'
234:         ctx.fillText('GAME OVER', w / 2, h / 2 - 30)
235:         ctx.fillStyle = '#fff'
236:         ctx.font = '18px monospace'
237:         ctx.fillText(`Score: ${scoreRef.current}`, w / 2, h / 2 + 10)
238:         ctx.fillText(`Best: ${highScore}`, w / 2, h / 2 + 36)
239:         ctx.font = '14px monospace'
240:         ctx.fillText('Tap or press Space to restart', w / 2, h / 2 + 70)
241:       }
242: 
243:       animRef.current = requestAnimationFrame(loop)
244:     }
245: 
246:     animRef.current = requestAnimationFrame(loop)
247: 
248:     return () => {
249:       cancelAnimationFrame(animRef.current)
250:       window.removeEventListener('resize', resize)
251:     }
252:   }, [highScore])
253: 
254:   const handleAction = useCallback(() => {
255:     if (stateRef.current === 'idle') {
256:       stateRef.current = 'playing'
257:       setGameState('playing')
258:       birdRef.current.velocity = JUMP_VELOCITY
259:     } else if (stateRef.current === 'playing') {
260:       birdRef.current.velocity = JUMP_VELOCITY
261:     } else if (stateRef.current === 'dead') {
262:       reset()
263:     }
264:   }, [reset])
265: 
266:   useEffect(() => {
267:     const onKeyDown = (e: KeyboardEvent) => {
268:       if (e.code === 'Space') {
269:         e.preventDefault()
270:         handleAction()
271:       }
272:     }
273:     window.addEventListener('keydown', onKeyDown)
274:     return () => window.removeEventListener('keydown', onKeyDown)
275:   }, [handleAction])
276: 
277:   return (
278:     <main className="flex flex-col items-center justify-center min-h-screen bg-gradient-to-b from-sky-400 to-sky-600 p-4">
279:       <canvas
280:         ref={canvasRef}
281:         onClick={handleAction}
282:         className="rounded-xl shadow-2xl cursor-pointer border-4 border-amber-900"
283:       />
284:       <div className="mt-4 flex gap-6 text-white font-mono text-sm">
285:         <span>Score: <strong>{score}</strong></span>
286:         <span>Best: <strong>{highScore}</strong></span>
287:       </div>
288:       <p className="mt-2 text-white/60 text-xs font-mono">
289:         Tap screen or press Space
290:       </p>
291:     </main>
292:   )
293: }
294: 
[END OF FILE — app/page.tsx is 294 lines; you have seen all of it.]
