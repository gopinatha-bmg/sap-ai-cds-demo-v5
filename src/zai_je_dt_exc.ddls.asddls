@AbapCatalog.sqlViewName: 'ZAI_JE_DT_EX_sql'
@AbapCatalog.compiler.compareFilter: true
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Journal Entry Date / Reference Exceptions'
@VDM.viewType: #CONSUMPTION
define view ZAI_JE_DT_EXC
  with parameters
    p_budat_from       : budat,
    p_budat_to         : budat,
    p_company_code     : bukrs,
    p_fiscal_year      : gjahr,
    p_amount_threshold : netwr_ap   -- NOTE: currency-blind; TODO convert or filter by waers
  as select from bkpf as h
    inner join   bseg as i on  i.bukrs = h.bukrs
                           and i.belnr = h.belnr
                           and i.gjahr = h.gjahr
{
  key h.bukrs                                            as CompanyCode,
  key h.belnr                                            as AccountingDocument,
  key h.gjahr                                            as FiscalYear,
  key i.buzei                                            as LineItem,
      h.blart                                            as DocumentType,
      h.bldat                                            as DocumentDate,
      h.budat                                            as PostingDate,
      h.xblnr                                            as ExternalReference,
      h.usnam                                            as EnteredBy,
      h.cpudt                                            as EntryDate,
      i.lifnr                                            as Supplier,
      i.hkont                                            as GLAccount,
      i.wrbtr                                            as AmountInDocCurrency,
      i.waers                                            as DocumentCurrency,

      dats_days_between( h.bldat, h.budat )              as DaysDocToPosting,

      // Single source of truth for the rule: delay strictly greater than 30 days
      case when dats_days_between( h.bldat, h.budat ) > 30
           then 'X' else ' ' end                         as PostingDelayFlag,
      case when h.xblnr = ''
           then 'X' else ' ' end                         as MissingReferenceFlag,

      // Criticality: 5 if both rules fire, else 3
      case when dats_days_between( h.bldat, h.budat ) > 30
             and h.xblnr = ''
           then cast( 5 as abap.int1 )
           else cast( 3 as abap.int1 )
      end                                                as RiskCriticality
}
where h.bukrs =  :p_company_code
  and h.gjahr =  :p_fiscal_year
  and h.budat >= :p_budat_from
  and h.budat <= :p_budat_to
  // Exclude reversing documents AND documents already reversed
  and h.stblg =  ''
  and h.stjah =  '0000'
  and i.wrbtr >= :p_amount_threshold
  // Use the same representation as the flag column to avoid drift
  and (    dats_days_between( h.bldat, h.budat ) > 30
        or h.xblnr = '' )
  // TODO: narrow by h.blart to document types that must carry an external reference
  //       (e.g. KR, RE) to reduce false positives on manual journals (SA).