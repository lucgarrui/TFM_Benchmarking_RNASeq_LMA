nextflow.enable.dsl = 2

include { QC } from './workflows/qc.nf'

workflow {
    QC()
}
