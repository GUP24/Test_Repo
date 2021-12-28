
CREATE  PROCEDURE BAFFPersonCoverageSelect
	@EmployerID Int

AS

SET NOCOUNT ON

/*
DECLARE	@EmployerID Int

SET		@EmployerID = 30485
*/

create table #EmployeeCoverage
	(
		indexValue 						int 				identity(1, 1), 
		EmployerID 						int, 
		PeriodID 						int, 
		BenefitID 						int, 
		PersonID 						int, 
		SSN 							char(11), 
		CoverageBeginDate				datetime, 
		CoverageChangeDate				datetime, 
		PlanCode 						varchar(10),
		PreTaxPersonPayPeriodAmount		money, 
		AfterTaxPersonPayPeriodAmount	money, 
		AfterTaxPersonAnnualAmount		money,
		PreTaxPersonAnnualAmount		money, 
		DataChangeDate 					datetime, 
		TaxBasisID 						int,
		BenefitTypeID					int,
		InternalExternal				char(1),
		CoverageAmount					money,
		PlanID	 						int,
		TierID 							int,
		InsuredTypeID					int,
		OptionID 						int,
		BenefitAmount					money,
		TimesSalaryAmount				money,
		Status 							char(1),
		ProductBAFFCode					varchar(30),
		OptionBAFFCode					varchar(30),
		CoverageLevelBAFFCode			varchar(30)
	)

INSERT	INTO #EmployeeCoverage
	(
		EmployerID 						,
		PeriodID 						,
		BenefitID 						,
		PersonID 						,
		SSN 							,
		CoverageBeginDate				,
		CoverageChangeDate				,
		PlanCode 						,
		PreTaxPersonPayPeriodAmount		,
		AfterTaxPersonPayPeriodAmount	,
		AfterTaxPersonAnnualAmount		,
		PreTaxPersonAnnualAmount		,
		DataChangeDate 					,
		TaxBasisID 						,
		BenefitTypeID					,
		InternalExternal				,
		CoverageAmount					,
		PlanID	 						,
		TierID 							,
		InsuredTypeID					,
		OptionID 						,
		BenefitAmount					,
		TimesSalaryAmount				,
		Status 							,
		ProductBAFFCode					,
		OptionBAFFCode					,
		CoverageLevelBAFFCode					
	)

SELECT 
		SI.EmployerID,
		SI.PeriodID,
		SI.BenefitID,
		P.PersonID,   
		P.SSN,
		Cast(SI.CoverageBeginDate as datetime(8)) AS CoverageBeginDate,
		Cast(SI.CoverageChangeDate as datetime(8)) AS CoverageChangeDate,
		SI.PlanCode,
		SI.PreTaxPersonPayPeriodAmount,
		SI.AfterTaxPersonPayPeriodAmount,
		SI.AfterTaxPersonAnnualAmount,
		SI.PreTaxPersonAnnualAmount,
		Cast(SI.DataChangeDate as datetime(8)) AS DataChangeDate,
		SI.TaxBasisID,
		SI.benefitTypeID,
		UBT.InternalExternal,
		SICL.CoverageAmount,
		SICM.PlanID,
		SICM.TierID,
		SICL.InsuredTypeID,
		SICDB.OptionID,
		SICDB.BenefitAmount,
		SICL.TimesSalaryAmount,
		SI.Status,
		NULL,
		CAST(SICM.PlanID AS varchar),
		CAST(SICM.TierID AS varchar)

FROM 	SelectionItem SI
		join Person P			
			on 	P.EmployerID 		= 	SI.EmployerId
 			and P.PersonID 			= 	SI.PersonID
		join UPCBenefitType UBT	
			on	SI.BenefitTypeId 	= 	UBT.BenefitTypeID
		
		inner join employerperiodbenefit epb 	on 	epb.employerid 		= 	SI.employerid 
												and epb.periodid 		= 	SI.periodid
												and epb.benefitid 		= 	SI.benefitid 
												and epb.BenefitTypeID 	= 	SI.BenefitTypeID 

		left outer join SelectionItemCoreMultiLevelCoverage SICM
			on 	SI.EmployerID 		= 	SICM.EmployerID
			and SI.PeriodID 		= 	SICM.PeriodID
			and SI.PersonID 		= 	SICM.PersonID
			and SI.BenefitID 		= 	SICM.BenefitID
			and SI.DependentID 		= 	SICM.DependentID
		left outer join SelectionItemCoreDisability SICDB
			on 	SI.EmployerID 		= 	SICDB.EmployerID
			and SI.PeriodID 		= 	SICDB.PeriodID
			and SI.BenefitID 		= 	SICDB.BenefitID
			and SI.PersonID 		= 	SICDB.PersonID
			and SI.DependentID 		= 	SICDB.DependentID
		left outer join SelectionItemCoreLife SICL
			on 	SI.EmployerID 		= 	SICL.EmployerID
			and SI.PeriodID 		= 	SICL.PeriodID
			and SI.BenefitID 		= 	SICL.BenefitID
			and SI.PersonID 		= 	SICL.PersonID
			and SI.DependentID 		= 	SICL.DependentID
		left outer join SelectionItemCoreFSA SICFSA
			on 	SI.EmployerID 		= 	SICFSA.EmployerID
			and SI.PeriodID 		= 	SICFSA.PeriodID
			and SI.BenefitID 		= 	SICFSA.BenefitID
			and SI.PersonID 		= 	SICFSA.PersonID
			and SI.DependentID 		= 	SICFSA.DependentID

where 	SI.EmployerID = @EmployerID
and 	SI.DependentID = 0
order by
		SI.PersonID


--	Core FSA
UPDATE	tn
SET		[ProductBAFFCode] = CDR.[BAFFCode]
FROM	#EmployeeCoverage AS tn
		INNER JOIN CoreDataReturn AS CDR	ON	CDR.[EmployerID]	=	tn.[EmployerID]
											AND	CDR.[PeriodID]		=	tn.[PeriodID]
											AND	CDR.[BenefitID]		=	tn.[BenefitID]
											AND	CDR.[GroupCode]		=	'BENEFIT' 
WHERE	tn.[BenefitTypeID] = 23


--	Core - MultiLevel (Medical, Dental, Vision, ...)
UPDATE	tn
SET		[ProductBAFFCode] = CDR.[BAFFCode]
FROM	#EmployeeCoverage AS tn
		INNER JOIN CoreDataReturn AS CDR	ON	CDR.[EmployerID]	=	tn.[EmployerID]
											AND	CDR.[PeriodID]		=	tn.[PeriodID]
											AND	CDR.[BenefitID]		=	tn.[BenefitID]
											AND	CDR.[GroupCode]		=	'PLAN:' + CAST(tn.[PlanID] AS varchar) + '-TIER:' + CAST(tn.[TierID] AS varchar)
WHERE	tn.[BenefitTypeID] = 25


--	Core - Life - Basic, Supplemental, ADD
UPDATE	tn
SET		[ProductBAFFCode] = CDR.[BAFFCode]
FROM	#EmployeeCoverage AS tn
		INNER JOIN SelectionItemCoreLife AS L	ON	L.[EmployerID]		=	tn.[EmployerID]
												AND	L.[PeriodID]		=	tn.[PeriodID]
												AND	L.[PersonID]		=	tn.[PersonID]
												AND	L.[BenefitID]		=	tn.[BenefitID]
												AND	L.[DependentID]		=	0
		INNER JOIN CoreDataReturn AS CDR		ON	CDR.[EmployerID]	=	tn.[EmployerID]
												AND	CDR.[PeriodID]		=	tn.[PeriodID]
												AND	CDR.[BenefitID]		=	tn.[BenefitID]
												AND	CDR.[GroupCode]		=	'INSURED:' + CAST(L.[InsuredTypeID] AS varchar)
WHERE	tn.[BenefitTypeID] IN (26, 27, 28)


--	Core - Disability
UPDATE	tn
SET		[ProductBAFFCode] = CDR.[BAFFCode]
FROM	#EmployeeCoverage AS tn
		INNER JOIN CoreDataReturn AS CDR	ON	CDR.[EmployerID]	=	tn.[EmployerID]
											AND	CDR.[PeriodID]		=	tn.[PeriodID]
											AND	CDR.[BenefitID]		=	tn.[BenefitID]
											AND	CDR.[GroupCode]		=	'BENEFIT' 
WHERE	tn.[BenefitTypeID] = 29


--	Core - 401k
UPDATE	tn
SET		[ProductBAFFCode] = CDR.[BAFFCode]
FROM	#EmployeeCoverage AS tn
		INNER JOIN CoreDataReturn AS CDR	ON	CDR.[EmployerID]	=	tn.[EmployerID]
											AND	CDR.[PeriodID]		=	tn.[PeriodID]
											AND	CDR.[BenefitID]		=	tn.[BenefitID]
											AND	CDR.[GroupCode]		=	'BENEFIT' 
WHERE	tn.[BenefitTypeID] = 30


UPDATE	tn
SET		[ProductBAFFCode] 	= 	
			CASE
				WHEN tn.[PlanCode] = 'PS2000' 	THEN '100'
				WHEN tn.[PlanCode] = 'IUL' 		THEN '103'
				WHEN tn.[PlanCode] = 'PSTERM' 	THEN '104'
				WHEN tn.[PlanCode] = 'ISTD05' 	THEN '111'
				WHEN tn.[PlanCode] = 'ACC' 		THEN '112'
				WHEN tn.[PlanCode] = 'PSPLUS' 	THEN '113'
				WHEN tn.[PlanCode] = 'HSI' 		THEN '114'
				WHEN tn.[PlanCode] = 'CRILL' 	THEN '115'
				WHEN tn.[PlanCode] = 'PS2KID' 	THEN '121'
				ELSE tn.[ProductBAFFCode]
			END,
		[OptionBAFFCode]	=	
			CASE
				WHEN tn.[PlanCode] = 'PS2000' 	THEN '100'
				WHEN tn.[PlanCode] = 'IUL' 		THEN '103'
				WHEN tn.[PlanCode] = 'PSTERM' 	THEN '104'
				WHEN tn.[PlanCode] = 'ISTD05' 	THEN '111'
				WHEN tn.[PlanCode] = 'ACC' 		THEN '112'
				WHEN tn.[PlanCode] = 'PSPLUS' 	THEN '113'
				WHEN tn.[PlanCode] = 'HSI' 		THEN '114'
				WHEN tn.[PlanCode] = 'CRILL' 	THEN '115'
				WHEN tn.[PlanCode] = 'PS2KID' 	THEN '121'
				ELSE tn.[OptionBAFFCode]
			END,
		[CoverageLevelBAFFCode]	=	
			CASE
				WHEN tn.[PlanCode] = 'PS2000' 	THEN '1'
				WHEN tn.[PlanCode] = 'IUL' 		THEN '1'
				WHEN tn.[PlanCode] = 'PSTERM' 	THEN '1'
				WHEN tn.[PlanCode] = 'ISTD05' 	THEN '1'
				WHEN tn.[PlanCode] = 'ACC' 		THEN '1'
				WHEN tn.[PlanCode] = 'PSPLUS' 	THEN '1'
				WHEN tn.[PlanCode] = 'HSI' 		THEN '1'
				WHEN tn.[PlanCode] = 'CRILL' 	THEN '1'
				WHEN tn.[PlanCode] = 'PS2KID' 	THEN '1'
				ELSE tn.[CoverageLevelBAFFCode]
			END
FROM	#EmployeeCoverage AS tn
WHERE	tn.[BenefitTypeID] NOT IN (23, 25, 26, 27, 28, 29, 30)


select 	*
from 	#EmployeeCoverage

drop table #EmployeeCoverage

GO
