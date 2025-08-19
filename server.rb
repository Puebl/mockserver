require 'socket'
require 'json'

PORT = 8000
server = TCPServer.new('0.0.0.0', PORT)
puts "MockServer on http://localhost:#{PORT}"

loop do
  socket = server.accept
  Thread.new(socket) do |client|
    begin
      request = ""
      while (line = client.gets)
        request << line
        break if line == "\r\n"
      end
      method, path, _ = request.lines.first&.split(' ')
      headers = {}
      request.lines[1..].each do |l|
        break if l == "\r\n"
        k, v = l.split(':', 2)
        headers[k.downcase] = v.strip if k && v
      end
      body = nil
      if headers['content-length']
        len = headers['content-length'].to_i
        body = client.read(len)
      end

      status = 200
      resp = {}
      if method == 'GET' && path == '/'
        resp = { ok: true, endpoints: ['/', '/time', '/echo (POST)'] }
      elsif method == 'GET' && path == '/time'
        resp = { time: Time.now.utc.iso8601 }
      elsif method == 'POST' && path == '/echo'
        parsed = (body && body.size > 0) ? JSON.parse(body) rescue { raw: body } : {}
        resp = { you_sent: parsed }
      else
        status = 404
        resp = { error: 'not found' }
      end

      json = JSON.generate(resp)
      client.write "HTTP/1.1 #{status} OK\r\n"
      client.write "Content-Type: application/json\r\n"
      client.write "Content-Length: #{json.bytesize}\r\n"
      client.write "Connection: close\r\n\r\n"
      client.write json
    rescue => e
      warn e
    ensure
      client.close
    end
  end
end
