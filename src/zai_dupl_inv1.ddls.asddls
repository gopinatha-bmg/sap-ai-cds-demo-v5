@AbapCatalog.sqlViewName: 'ZAI_DUPL_INV_sql'
@AbapCatalog.compiler.compareFilter: true
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Duplicate Vendor Invoice Exceptions'
@VDM.viewType: #CONSUMPTION
define view ZAI_DUPL_INV1
  with parameters
    @EndUserText.label: 'Creation Date From'
    p_creation_date_from : budat,
    @EndUserText.label: 'Creation Date To'
    p_creation_date_to   : budat,
    @EndUserText.label: 'Company Code'
    p_company_code       : bukrs,
    @EndUserText.label: 'Fiscal Year'
    p_fiscal_year        : gjahr,
    @EndUserText.label: 'Amount Threshold'
    p_amount_threshold   : wrbtr
  as select from bkpf as h1
    inner join bseg as i1
      on  h1.bukrs = i1.bukrs
      and h1.belnr = i1.belnr
      and h1.gjahr = i1.gjahr
    inner join bkpf as h2
      on  h2.bukrs = h1.bukrs
      and h2.gjahr = h1.gjahr
      and h2.cpudt >= :p_creation_date_from
      and h2.cpudt <= :p_creation_date_to
      and h2.stblg = ''
      and h2.belnr > h1.belnr
      and h2.waers = h1.waers
      and h2.xblnr = h1.xblnr
    inner join bseg as i2
      on  i2.bukrs = h2.bukrs
      and i2.belnr = h2.belnr
      and i2.gjahr = h2.gjahr
      and i2.koart = 'K'
      and i2.lifnr = i1.lifnr
      and i2.wrbtr = i1.wrbtr
{
  key h1.bukrs                              as CompanyCode,
  key h1.gjahr                              as FiscalYear,
  key h1.belnr                              as AccountingDocument,
  key i1.buzei                              as AccountingDocumentItem,
      h1.cpudt                              as CreationDate,
      h1.budat                              as PostingDate,
      h1.blart                              as DocumentType,
      h1.xblnr                              as ReferenceDocument,
      i1.lifnr                              as Vendor,
      h1.waers                              as Currency,
      i1.wrbtr                              as Amount,
      h2.belnr                              as MatchedDocument,
      h2.cpudt                              as MatchedCreationDate,
      cast( 3 as abap.int1 )                as RiskCriticality
}
where h1.cpudt >= :p_creation_date_from
  and h1.cpudt <= :p_creation_date_to
  and h1.bukrs = :p_company_code
  and h1.gjahr = :p_fiscal_year
  and h1.stblg = ''
  and i1.koart = 'K'
  and i1.wrbtr >= :p_amount_threshold