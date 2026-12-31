package io.mixedbits.openmente.mobile

import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.AtomicFile
import java.io.File
import java.security.KeyStore
import java.security.SecureRandom
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

internal object SimulatorIdentity {
    private const val alias = "openmente-local-signing-v1"

    fun seed(mode: String, directory: File): ByteArray {
        if (mode == "once") return ByteArray(0)
        require(mode == "remember" || mode == "return")
        val file = AtomicFile(File(directory, "local-signing-v1"))
        val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        if (mode == "remember") {
            val generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
            generator.init(KeyGenParameterSpec.Builder(alias,
                KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
                .setKeySize(256).setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE).build())
            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
            cipher.init(Cipher.ENCRYPT_MODE, generator.generateKey())
            val seed = ByteArray(32).also { SecureRandom().nextBytes(it) }
            val sealed = try { cipher.iv + cipher.doFinal(seed) } finally { seed.fill(0) }
            val out = file.startWrite()
            try {
                out.write(sealed)
                file.finishWrite(out)
            } catch (e: Exception) {
                file.failWrite(out)
                throw e
            }
        }
        val bytes = file.readFully()
        require(bytes.size == 12 + 32 + 16)
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.DECRYPT_MODE, store.getKey(alias, null) as SecretKey,
            GCMParameterSpec(128, bytes, 0, 12))
        return cipher.doFinal(bytes, 12, bytes.size - 12)
    }
}
