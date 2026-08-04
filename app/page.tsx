'use client'

import { useEffect, useRef, useState, useCallback } from 'react'

const GRAVITY = 0.5
const JUMP_VELOCITY = -7
const PIPE_SPEED = 2
const PIPE_WIDTH = 60
const PIPE_GAP = 140
const PIPE_SPAWN_INTERVAL = 90
const BIRD_SIZE = 30
const GROUND_HEIGHT = 80

type GameState = 'idle' | 'playing' | 'dead'

interface Bird {
  y: number
  velocity: number
}

interface Pipe {
  x: number
  topHeight: number
  scored: boolean
}

export default function FlappyBird() {
  const canvasRef = useRef<HTMLCanvasElement>(null)
  const birdRef = useRef<Bird>({ y: 0, velocity: 0 })
  const pipesRef = useRef<Pipe[]>([])
  const frameRef = useRef(0)
  const scoreRef = useRef(0)
  const stateRef = useRef<GameState>('idle')
  const animRef = useRef<number>(0)
  const canvasWRef = useRef(400)
  const canvasHRef = useRef(600)

  const [score, setScore] = useState(0)
  const [highScore, setHighScore] = useState(0)
  const [gameState, setGameState] = useState<GameState>('idle')

  const reset = useCallback(() => {
    const h = canvasHRef.current
    birdRef.current = { y: h / 2 - BIRD_SIZE / 2, velocity: 0 }
    pipesRef.current = []
    frameRef.current = 0
    scoreRef.current = 0
    stateRef.current = 'idle'
    setScore(0)
    setGameState('idle')
  }, [])

  useEffect(() => {
    const stored = localStorage.getItem('flappy-high')
    if (stored) setHighScore(parseInt(stored, 10))
  }, [])

  useEffect(() => {
    const canvas = canvasRef.current
    if (!canvas) return
    const ctx = canvas.getContext('2d')
    if (!ctx) return

    const resize = () => {
      const maxW = Math.min(window.innerWidth - 32, 500)
      const maxH = Math.min(window.innerHeight - 160, 700)
      const ratio = maxW / maxH > 2 / 3 ? 2 / 3 : maxW / maxH
      canvas.width = maxH * ratio
      canvas.height = maxH
      canvasWRef.current = canvas.width
      canvasHRef.current = canvas.height
      if (stateRef.current === 'idle') {
        birdRef.current.y = canvas.height / 2 - BIRD_SIZE / 2
      }
    }

    resize()
    window.addEventListener('resize', resize)

    const drawBird = (y: number) => {
      const x = 60
      ctx.fillStyle = '#facc15'
      ctx.beginPath()
      ctx.arc(x + BIRD_SIZE / 2, y + BIRD_SIZE / 2, BIRD_SIZE / 2, 0, Math.PI * 2)
      ctx.fill()
      ctx.fillStyle = '#f97316'
      ctx.beginPath()
      ctx.arc(x + BIRD_SIZE * 0.65, y + BIRD_SIZE * 0.35, 5, 0, Math.PI * 2)
      ctx.fill()
      ctx.fillStyle = '#000'
      ctx.beginPath()
      ctx.arc(x + BIRD_SIZE * 0.7, y + BIRD_SIZE * 0.3, 2, 0, Math.PI * 2)
      ctx.fill()
    }

    const drawPipe = (pipe: Pipe) => {
      const h = canvasHRef.current
      const groundY = h - GROUND_HEIGHT
      const grad = ctx.createLinearGradient(pipe.x, 0, pipe.x + PIPE_WIDTH, 0)
      grad.addColorStop(0, '#22c55e')
      grad.addColorStop(1, '#166534')
      ctx.fillStyle = grad
      ctx.fillRect(pipe.x, 0, PIPE_WIDTH, pipe.topHeight)
      ctx.fillStyle = '#15803d'
      ctx.fillRect(pipe.x - 4, pipe.topHeight - 30, PIPE_WIDTH + 8, 30)

      const bottomPipeTop = pipe.topHeight + PIPE_GAP
      ctx.fillStyle = grad
      ctx.fillRect(pipe.x, bottomPipeTop, PIPE_WIDTH, groundY - bottomPipeTop)
      ctx.fillStyle = '#15803d'
      ctx.fillRect(pipe.x - 4, bottomPipeTop, PIPE_WIDTH + 8, 30)
    }

    const drawGround = () => {
      const h = canvasHRef.current
      const groundY = h - GROUND_HEIGHT
      ctx.fillStyle = '#92400e'
      ctx.fillRect(0, groundY, canvas.width, GROUND_HEIGHT)
      ctx.fillStyle = '#65a30d'
      ctx.fillRect(0, groundY, canvas.width, 6)
      ctx.fillStyle = '#a3e635'
      ctx.fillRect(0, groundY + 2, canvas.width, 2)
    }

    const detectCollision = (bird: Bird, pipes: Pipe[]) => {
      const h = canvasHRef.current
      const groundY = h - GROUND_HEIGHT
      const bx = 60
      const by = bird.y
      const bRight = bx + BIRD_SIZE
      const bBottom = by + BIRD_SIZE

      if (bBottom >= groundY || by <= 0) return true

      for (const pipe of pipes) {
        if (
          bRight > pipe.x &&
          bx < pipe.x + PIPE_WIDTH
        ) {
          if (by < pipe.topHeight || bBottom > pipe.topHeight + PIPE_GAP) {
            return true
          }
        }
      }
      return false
    }

    const loop = () => {
      const w = canvasWRef.current
      const h = canvasHRef.current
      const groundY = h - GROUND_HEIGHT
      ctx.clearRect(0, 0, w, h)

      ctx.fillStyle = '#87CEEB'
      ctx.fillRect(0, 0, w, h)

      if (stateRef.current === 'playing') {
        const bird = birdRef.current
        bird.velocity += GRAVITY
        bird.y += bird.velocity

        frameRef.current++
        if (frameRef.current % PIPE_SPAWN_INTERVAL === 0) {
          const minH = 40
          const maxH = groundY - PIPE_GAP - 40
          const topHeight = Math.floor(Math.random() * (maxH - minH)) + minH
          pipesRef.current.push({ x: w, topHeight, scored: false })
        }

        for (let i = pipesRef.current.length - 1; i >= 0; i--) {
          pipesRef.current[i].x -= PIPE_SPEED
          if (pipesRef.current[i].x + PIPE_WIDTH < 0) {
            pipesRef.current.splice(i, 1)
          }
        }

        for (const pipe of pipesRef.current) {
          if (!pipe.scored && pipe.x + PIPE_WIDTH < 60) {
            pipe.scored = true
            scoreRef.current++
            setScore(scoreRef.current)
          }
        }

        if (detectCollision(bird, pipesRef.current)) {
          stateRef.current = 'dead'
          setGameState('dead')
          if (scoreRef.current > highScore) {
            setHighScore(scoreRef.current)
            localStorage.setItem('flappy-high', scoreRef.current.toString())
          }
        }
      }

      pipesRef.current.forEach(drawPipe)
      drawGround()

      const bird = birdRef.current
      const rotation = stateRef.current === 'playing'
        ? Math.min(Math.max(bird.velocity * 0.08, -0.5), 0.8)
        : 0
      ctx.save()
      ctx.translate(60 + BIRD_SIZE / 2, bird.y + BIRD_SIZE / 2)
      ctx.rotate(rotation)
      ctx.translate(-(60 + BIRD_SIZE / 2), -(bird.y + BIRD_SIZE / 2))
      drawBird(bird.y)
      ctx.restore()

      ctx.fillStyle = '#fff'
      ctx.font = 'bold 32px monospace'
      ctx.textAlign = 'center'
      ctx.strokeStyle = '#000'
      ctx.lineWidth = 3
      ctx.strokeText(`${scoreRef.current}`, w / 2, 48)
      ctx.fillText(`${scoreRef.current}`, w / 2, 48)

      if (stateRef.current === 'idle') {
        ctx.fillStyle = 'rgba(0,0,0,0.4)'
        ctx.fillRect(0, 0, w, h / 2)
        ctx.fillStyle = '#fff'
        ctx.font = 'bold 28px monospace'
        ctx.textAlign = 'center'
        ctx.fillText('FLAPPY BIRD', w / 2, h / 2 - 20)
        ctx.font = '16px monospace'
        ctx.fillText('Tap or press Space to start', w / 2, h / 2 + 40)
      }

      if (stateRef.current === 'dead') {
        ctx.fillStyle = 'rgba(0,0,0,0.5)'
        ctx.fillRect(0, 0, w, h)
        ctx.fillStyle = '#f87171'
        ctx.font = 'bold 32px monospace'
        ctx.textAlign = 'center'
        ctx.fillText('GAME OVER', w / 2, h / 2 - 30)
        ctx.fillStyle = '#fff'
        ctx.font = '18px monospace'
        ctx.fillText(`Score: ${scoreRef.current}`, w / 2, h / 2 + 10)
        ctx.fillText(`Best: ${highScore}`, w / 2, h / 2 + 36)
        ctx.font = '14px monospace'
        ctx.fillText('Tap or press Space to restart', w / 2, h / 2 + 70)
      }

      animRef.current = requestAnimationFrame(loop)
    }

    animRef.current = requestAnimationFrame(loop)

    return () => {
      cancelAnimationFrame(animRef.current)
      window.removeEventListener('resize', resize)
    }
  }, [highScore])

  const handleAction = useCallback(() => {
    if (stateRef.current === 'idle') {
      stateRef.current = 'playing'
      setGameState('playing')
      birdRef.current.velocity = JUMP_VELOCITY
    } else if (stateRef.current === 'playing') {
      birdRef.current.velocity = JUMP_VELOCITY
    } else if (stateRef.current === 'dead') {
      reset()
    }
  }, [reset])

  useEffect(() => {
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.code === 'Space') {
        e.preventDefault()
        handleAction()
      }
    }
    window.addEventListener('keydown', onKeyDown)
    return () => window.removeEventListener('keydown', onKeyDown)
  }, [handleAction])

  return (
    <main className="flex flex-col items-center justify-center min-h-screen bg-gradient-to-b from-sky-400 to-sky-600 p-4">
      <canvas
        ref={canvasRef}
        onClick={handleAction}
        className="rounded-xl shadow-2xl cursor-pointer border-4 border-amber-900"
      />
      <div className="mt-4 flex gap-6 text-white font-mono text-sm">
        <span>Score: <strong>{score}</strong></span>
        <span>Best: <strong>{highScore}</strong></span>
      </div>
      <p className="mt-2 text-white/60 text-xs font-mono">
        Tap screen or press Space
      </p>
    </main>
  )
}
