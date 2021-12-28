CREATE PROCEDURE  stage.eeMapper.[sp_get_MapperNextYearPersonCoveragesInfo_Given_PersonsID_55]
							@intMapEmpID	int,
							@intMapJobID	int,
							@intPersonsID	int

/******************************************************************
Purpose :   This stored procedure will return all rows and columns from Mapper PersonCoverage table

Inputs  :	@intMapJobID	map job  id

Returns :   record set

Authors :	Hung Bui	Created		02/21/2003
			Hung Bui	Modified	03/14/2003
									5.0
			Thuy Bui	Modified	04/20/2004
									5.5
									Added
										[OriginalVolume]		= NULL,
										[VolumeAge]				= '',
									before RatePer
*******************************************************************/

AS

SET NOCOUNT ON

SELECT 	
		[EffectiveDate] 		= '',
		[PersonsID] 			= CAST(PC.[CampusPersonsID] AS varchar),
		[PersonsCoverageID] 	= '',
		[EventsID] 				= '2',
		[EventDate] 			= CONVERT(varchar, GETDATE(), 101),
		[EmployersID] 			= CAST(PC.[EmployersID] AS varchar),
		[ProductsID] 			= CAST(PC.[ProductsID] AS varchar),
		[OptionsID] 			= CAST(PC.[OptionsID] AS varchar),
		[PCPName1] 				= PC.[PCPName1],
		[PCPName2] 				= PC.[PCPName1],
		[EmptyFlag] 			= '0',
		[TaxFlag] 				= CAST(PROD.[TaxBasis] AS varchar),
		[EOIRequiredFlag] 		= 'False',
		[SameOptionFlag] 		= '0',
		[SameCovFlag] 			= '0',
		[EOICoverageTypeFlag] 	= '0',
		[CoverageLevelsID] 		= CAST(PC.[eeCoverageLevelsID] AS varchar),
		[Volume] 				= CAST(PC.[Volume] AS varchar),
		[PayPeriodCostPre] 		= CAST(PC.[PayPeriodCostPre] AS varchar),
		[GoalAmount] 			= CAST(PC.[GoalAmount] AS varchar),
		[Rate] 					= CAST(PC.[Rate] AS varchar),
		[Premium] 				= CAST(PC.[MonthlyPremium] AS varchar),
		[MonthlyCostPre] 		= CAST(PC.[MonthlyCostPre] AS varchar),
		[ApprovalFlag] 			= 'Approved',
		[ProofDocument] 		= '',
		[ProofRequiredDate] 	= '',
		[AuditLogonID] 			= '-99',
		[PayPeriodCostPost] 	= CAST(PC.[PayPeriodCostPost] AS varchar),
		[MonthlyCostPost] 		= CAST(PC.[MonthlyCostPost] AS varchar),
		[EstPCP1Patient]		= CAST(PC.[EstPCP1Patient] AS varchar),
		[EstPCP2Patient]		= CAST(PC.[EstPCP2Patient] AS varchar),
		[OriginalVolume]		= NULL,
		[VolumeAge]				= '',
		[RatePer]				= CAST(PC.[RatePer] AS varchar)

FROM	AppPersonCoverage50 AS PC 
		INNER JOIN camProducts AS PROD
			ON PROD.[EmployersID] = PC.[EmployersID]
			AND PROD.[ProductsID] = PC.[ProductsID]

WHERE	PC.[mapJobsID] = @intMapJobID
AND		PC.[CampusPersonsID] = CAST(@intPersonsID AS varchar)
AND		(
		(pc.ChangeFlag IS NULL) OR 
		(pc.ChangeFlag NOT IN ('I', 'U'))
		)


ORDER BY
		PC.[ProductsID]
		
		
RETURN







go
dba.stagetodbo
go
