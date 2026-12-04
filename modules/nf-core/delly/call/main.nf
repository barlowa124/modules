// Copyright (c) the nf-core community under an open-source MIT license.
// See https://github.com/nf-core/modules for full license, file patching instructions and upstream contributing.

process DELLY_CALL {
    tag "$meta.id"
    label 'process_medium'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/00/000d8cbfafd78eec5ad6326cb4a8f837b09a4e5943d3d95a713994c893aaa45b/data'
        : 'community.wave.seqera.io/library/delly:2.8.2--3020153ac05cca41'}"

    input:
    tuple val(meta), path(input), path(input_index), path(vcf), path(vcf_index), path(exclude_bed)
    tuple val(meta2), path(fasta)
    tuple val(meta3), path(fai)
    val(suffix)

    output:
    tuple val(meta), path("*.{bcf,vcf.gz}")  , emit: bcf
    tuple val(meta), path("*.{csi,tbi}")     , emit: csi
    tuple val("${task.process}"), val('delly'), eval("delly --version |& sed -n '1s/Delly version: *v//p'"), emit: versions_delly, topic: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def args = task.ext.args ?: ''
    def args2 = task.ext.args2 ?: ''
    def prefix = task.ext.prefix ?: "${meta.id}"

    def exclude = exclude_bed ? "--exclude ${exclude_bed}" : ""

    def bcf_output = suffix == "bcf" ? "--outfile ${prefix}.bcf" : ""
    def vcf_output = suffix == "vcf" ? "| bgzip ${args2} --threads ${task.cpus} --stdout > ${prefix}.vcf.gz && tabix ${prefix}.vcf.gz" : ""

    def genotype = vcf ? "--vcffile ${vcf}" : ""

    """
    delly \\
        call \\
        ${args} \\
        --threads ${task.cpus} \\
        ${bcf_output} \\
        --genome ${fasta} \\
        ${genotype} \\
        ${exclude} \\
        ${input} \\
        ${vcf_output}
    """

    stub:
    def prefix = task.ext.prefix ?: "${meta.id}"

    def bcf_output = suffix == "bcf" ? "touch ${prefix}.bcf && touch ${prefix}.bcf.csi" : ""
    def vcf_output = suffix == "vcf" ? "echo '' | gzip > ${prefix}.vcf.gz && touch ${prefix}.vcf.gz.tbi" : ""

    """
    ${bcf_output}
    ${vcf_output}
    """
}
