CREATE PROCEDURE stage.sp_ESO_JobLogic_Caseys_S22_Confirmation_Mailer_ESO
        ( 
		        @intEmployersID  as int, 
		        @intJobsID    as int, 
		        @intLogLoadID  as int, 
		        @intTestMode  as int, 
		        @intAuditMode  as int, 
		        @intTrackChanges  as int 
        ) 


AS


/******************************************************************
Purpose :	This Proc will run Job specific logic for the Proprietary data feed
			from Caseys to Unum ESO for the Confirmation Mailer

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Anthony				09/21/2009		Created per TD #3593 (BAEDI) 

			Gopala				10/19/2009		Modified QC #3593
												Removed logic to format MiscFields 2,3,4,5,7
		

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 68
SET		@intJobsID 			= 1104
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_ESO_JobLogic_Caseys_S22_Confirmation_Mailer_ESO]	@intEmployersID, 
																			@intJobsID,
																			@intLogLoadID,
																			@intTestMode,
																			@intAuditMode,
																			@intTrackChanges
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)


/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 68
	SET		@intJobsID 			= 1104
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_ESO_JobLogic_Caseys_S22_Confirmation_Mailer_ESO'





/*************************************************************************
		Additional Mapping (if any)
*************************************************************************/

/*************************************************************************
		Populate EmployeeBasicLifeCoverage for Product 13
*************************************************************************/
Update DO
Set DO.[EmployeeBasicLIFECoverage] = PC.[Volume]
From DataOutESO AS DO
	INNER JOIN PersonCoverageCampus AS PC
		ON PC.[MapJobsID]		= DO.[MapJobsID]
		AND PC.[PersonsID]		= DO.[PersonsID]
	INNER JOIN camProducts AS PROD
		ON 	PROD.[EmployersID]	= PC.[EmployersID] 	
		AND PROD.[ProductsID]	= PC.[ProductsID]
		AND PROD.[EmployerKey]	= 13
	INNER JOIN camOptions AS OPT
		ON	OPT.[EmployersID]	=	PC.[EmployersID]
		AND	OPT.[ProductsID]	=	PC.[ProductsID]
		AND	OPT.[OptionsID]		=	PC.[OptionsID]
		AND	OPT.[OptOutFlag]	=	0
Where DO.[MapJobsID] = @intJobsID

/*************************************************************************
		Populate EmployeeVolLIFECurrentElection for Product 14
*************************************************************************/
Update DO
Set DO.[EmployeeVolLIFECurrentElection] = PC.[Volume]
From DataOutESO AS DO
	INNER JOIN PersonCoverageCampus AS PC
		ON PC.[MapJobsID]		= DO.[MapJobsID]
		AND PC.[PersonsID]		= DO.[PersonsID]
	INNER JOIN camProducts AS PROD
		ON  PROD.[EmployersID]	= PC.[EmployersID] 	
		AND PROD.[ProductsID]	= PC.[ProductsID]
		AND PROD.[EmployerKey]	= 14
	INNER JOIN camOptions AS OPT
		ON	OPT.[EmployersID]	=	PC.[EmployersID]
		AND	OPT.[ProductsID]	=	PC.[ProductsID]
		AND	OPT.[OptionsID]		=	PC.[OptionsID]
		AND	OPT.[OptOutFlag]	=	0
Where DO.[MapJobsID] = @intJobsID 
/*************************************************************************
		Populate MiscField2 for Product 14
*************************************************************************/

Update DO
Set DO.[MiscField2] = PC.[PayPeriodCostPost]
From DataOutESO AS DO
	INNER JOIN PersonCoverageCampus AS PC
		ON PC.[MapJobsID]		= DO.[MapJobsID]
		AND PC.[PersonsID]		= DO.[PersonsID]
	INNER JOIN camProducts AS PROD
		ON 	PROD.[EmployersID]	= PC.[EmployersID] 	
		AND PROD.[ProductsID]	= PC.[ProductsID]
		AND PROD.[EmployerKey]	= 14
	INNER JOIN camOptions AS OPT
		ON	OPT.[EmployersID]	=	PC.[EmployersID]
		AND	OPT.[ProductsID]	=	PC.[ProductsID]
		AND	OPT.[OptionsID]		=	PC.[OptionsID]
		AND	OPT.[OptOutFlag]	=	0
Where DO.[MapJobsID] = @intJobsID
/*************************************************************************
		Populate SpouseVolLIFECurrentElection for Product 16
*************************************************************************/

Update DO
Set DO.[SpouseVolLIFECurrentElection] = PC.[Volume]
From DataOutESO AS DO
	INNER JOIN PersonCoverageCampus AS PC
		ON PC.[MapJobsID]		= DO.[MapJobsID]
		AND PC.[PersonsID]		= DO.[PersonsID]
	INNER JOIN camProducts AS PROD
		ON 	PROD.[EmployersID]	= PC.[EmployersID] 	
		AND PROD.[ProductsID]	= PC.[ProductsID]
		AND PROD.[EmployerKey]	= 16
	INNER JOIN camOptions AS OPT
		ON	OPT.[EmployersID]	=	PC.[EmployersID]
		AND	OPT.[ProductsID]	=	PC.[ProductsID]
		AND	OPT.[OptionsID]		=	PC.[OptionsID]
		AND	OPT.[OptOutFlag]	=	0
Where DO.[MapJobsID] = @intJobsID
/*************************************************************************
		Populate SpouseVolLIFECurrentElection for Product 16
*************************************************************************/

Update DO
Set DO.[MiscField3] = PC.[PayPeriodCostPost]
From DataOutESO AS DO
	INNER JOIN PersonCoverageCampus AS PC
		ON PC.[MapJobsID]		= DO.[MapJobsID]
		AND PC.[PersonsID]		= DO.[PersonsID]
	INNER JOIN camProducts AS PROD
		ON 	PROD.[EmployersID]	= PC.[EmployersID] 	
		AND PROD.[ProductsID]	= PC.[ProductsID]
		AND PROD.[EmployerKey]	= 16
	INNER JOIN camOptions AS OPT
		ON	OPT.[EmployersID]	=	PC.[EmployersID]
		AND	OPT.[ProductsID]	=	PC.[ProductsID]
		AND	OPT.[OptionsID]		=	PC.[OptionsID]
		AND	OPT.[OptOutFlag]	=	0
Where DO.[MapJobsID] = @intJobsID

/*************************************************************************
		Populate ChildVolLIFECurrentElection for Product 18
*************************************************************************/

Update DO
Set DO.[ChildVolLIFECurrentElection] = PC.[Volume]
From DataOutESO AS DO
	INNER JOIN PersonCoverageCampus AS PC
		ON PC.[MapJobsID]		= DO.[MapJobsID]
		AND PC.[PersonsID]		= DO.[PersonsID]
	INNER JOIN camProducts AS PROD
		ON 	PROD.[EmployersID]	= PC.[EmployersID] 	
		AND PROD.[ProductsID]	= PC.[ProductsID]
		AND PROD.[EmployerKey]	= 18
	INNER JOIN camOptions AS OPT
		ON	OPT.[EmployersID]	=	PC.[EmployersID]
		AND	OPT.[ProductsID]	=	PC.[ProductsID]
		AND	OPT.[OptionsID]		=	PC.[OptionsID]
		AND	OPT.[OptOutFlag]	=	0
Where DO.[MapJobsID] = @intJobsID 


/*************************************************************************
		Populate Misc4 for Product 18
*************************************************************************/

Update DO
Set DO.[MiscField4] = PC.[PayPeriodCostPost]
From DataOutESO AS DO
	INNER JOIN PersonCoverageCampus AS PC
		ON PC.[MapJobsID]		= DO.[MapJobsID]
		AND PC.[PersonsID]		= DO.[PersonsID]
	INNER JOIN camProducts AS PROD
		ON 	PROD.[EmployersID]	= PC.[EmployersID] 	
		AND PROD.[ProductsID]	= PC.[ProductsID]
		AND PROD.[EmployerKey]	= 18
	INNER JOIN camOptions AS OPT
		ON	OPT.[EmployersID]	=	PC.[EmployersID]
		AND	OPT.[ProductsID]	=	PC.[ProductsID]
		AND	OPT.[OptionsID]		=	PC.[OptionsID]
		AND	OPT.[OptOutFlag]	=	0
Where DO.[MapJobsID] = @intJobsID 

/*************************************************************************
		Populate EmployeeBasicLTDCurrentElection for Product 6
*************************************************************************/

Update DO
Set DO.[EmployeeBasicLTDCoverage] = 60
From DataOutESO AS DO
	INNER JOIN PersonCoverageCampus AS PC
		ON PC.[MapJobsID]		= DO.[MapJobsID]
		AND PC.[PersonsID]		= DO.[PersonsID]
	INNER JOIN camProducts AS PROD
		ON 	PROD.[EmployersID]	= PC.[EmployersID] 	
		AND PROD.[ProductsID]	= PC.[ProductsID]
		AND PROD.[EmployerKey]	= 6
	INNER JOIN camOptions AS OPT
		ON	OPT.[EmployersID]	=	PC.[EmployersID]
		AND	OPT.[ProductsID]	=	PC.[ProductsID]
		AND	OPT.[OptionsID]		=	PC.[OptionsID]
		AND	OPT.[OptOutFlag]	=	0
		AND	OPT.[EmployerKey]	!=	99
Where DO.[MapJobsID] = @intJobsID 

/*************************************************************************
		Populate EmployeeVolSTDCurrentElection for Product 5
*************************************************************************/

Update DO
Set DO.[EmployeeVolSTDCurrentElection] = 60
From DataOutESO AS DO
	INNER JOIN PersonCoverageCampus AS PC
		ON PC.[MapJobsID]		= DO.[MapJobsID]
		AND PC.[PersonsID]		= DO.[PersonsID]
	INNER JOIN camProducts AS PROD
		ON 	PROD.[EmployersID]	= PC.[EmployersID] 	
		AND PROD.[ProductsID]	= PC.[ProductsID]
		AND PROD.[EmployerKey]	= 5
	INNER JOIN camOptions AS OPT
		ON	OPT.[EmployersID]	=	PC.[EmployersID]
		AND	OPT.[ProductsID]	=	PC.[ProductsID]
		AND	OPT.[OptionsID]		=	PC.[OptionsID]
		AND	OPT.[OptOutFlag]	=	0
		AND OPT.[EmployerKey]	!=	99
Where DO.[MapJobsID] = @intJobsID 

/************************************************************************* 
  Populate Misc Fields - Coverage
*************************************************************************/ 

Update DO 
Set DO.[MiscField5] = PC.[PayPeriodCostPost] 
From DataOutESO AS DO 
	INNER JOIN PersonCoverageCampus AS PC 
		ON PC.[MapJobsID]  = DO.[MapJobsID] 
		AND PC.[PersonsID]  = DO.[PersonsID] 
	INNER JOIN camProducts AS PROD
		ON 	PROD.[EmployersID]	= PC.[EmployersID] 	
		AND PROD.[ProductsID]	= PC.[ProductsID]
		AND PROD.[EmployerKey]	= 6
	INNER JOIN camOptions AS OPT
		ON	OPT.[EmployersID]	=	PC.[EmployersID]
		AND	OPT.[ProductsID]	=	PC.[ProductsID]
		AND	OPT.[OptionsID]		=	PC.[OptionsID]
		AND	OPT.[OptOutFlag]	=	0
Where DO.[MapJobsID] = @intJobsID 

Update DO 
Set DO.[MiscField6] = 
		CASE  PC.[eeCoverageLevelsID]
			WHEN 10 THEN '14 Days' 
			ELSE '7 Days'
		END
From DataOutESO AS DO 
	INNER JOIN PersonCoverageCampus AS PC 
		ON PC.[MapJobsID]  = DO.[MapJobsID] 
		AND PC.[PersonsID]  = DO.[PersonsID] 
	INNER JOIN camProducts AS PROD
		ON 	PROD.[EmployersID]	= PC.[EmployersID] 	
		AND PROD.[ProductsID]	= PC.[ProductsID]
		AND PROD.[EmployerKey]	= 5
	INNER JOIN camOptions AS OPT
		ON	OPT.[EmployersID]	=	PC.[EmployersID]
		AND	OPT.[ProductsID]	=	PC.[ProductsID]
		AND	OPT.[OptionsID]		=	PC.[OptionsID]
		AND	OPT.[OptOutFlag]	=	0
		AND	OPT.[EmployerKey]	=	1
Where DO.[MapJobsID] = @intJobsID 

Update DO 
Set DO.[MiscField7] = PC.[PayPeriodCostPost] 
From DataOutESO AS DO 
	INNER JOIN PersonCoverageCampus AS PC 
		ON PC.[MapJobsID]  = DO.[MapJobsID] 
		AND PC.[PersonsID]  = DO.[PersonsID] 
	INNER JOIN camProducts AS PROD
		ON 	PROD.[EmployersID]	= PC.[EmployersID] 	
		AND PROD.[ProductsID]	= PC.[ProductsID]
		AND PROD.[EmployerKey]	= 5
	INNER JOIN camOptions AS OPT
		ON	OPT.[EmployersID]	=	PC.[EmployersID]
		AND	OPT.[ProductsID]	=	PC.[ProductsID]
		AND	OPT.[OptionsID]		=	PC.[OptionsID]
		AND	OPT.[OptOutFlag]	=	0
Where DO.[MapJobsID] = @intJobsID 

Update DO 
Set DO.[MiscField8] = (
							CAST(ISNULL(DO.[MiscField2], 0) AS decimal(18, 2)) +
							CAST(ISNULL(DO.[MiscField3], 0) AS decimal(18, 2)) +
							CAST(ISNULL(DO.[MiscField4], 0) AS decimal(18, 2)) +
							CAST(ISNULL(DO.[MiscField5], 0) AS decimal(18, 2)) +
							CAST(ISNULL(DO.[MiscField7], 0) AS decimal(18, 2)) 
					  )
From DataOutESO AS DO 
Where DO.[MapJobsID] = @intJobsID 



/************************************************************************* 
  Populate Misc Fields - Beneficiaries - IsPrimary = 0
*************************************************************************/ 

-- Create Temp Table to hold Beneficiary Data
create table #Beneficiary0
	(
	PersonsID 		int,
	DependentsID 	int,
	DependentSSN    varchar(50),
	LastFirstName 	varchar(101),
	FirstLastName 	varchar(101),
	Relation 		varchar(50),
	Percentage 		decimal(18,2) 	NULL,
	DepOrder 		int 			NULL
	)

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'create temp table #Beneficiary ', 1, -1, @@ERROR

-- Fill the Temp Table 
INSERT 	INTO #Beneficiary0	
		(
		PersonsID,
		DependentsID,
		DependentSSN,
		LastFirstName,
		FirstLastName,
		Relation,
		Percentage
		)
		select 	distinct
				P.PersonsID,
				D.DependentsID,
				D.SSN,
				RTRIM(ISNULL(D.[LastName], '')) + ' ' + RTRIM(ISNULL(D.[FirstName], '')),
				RTRIM(ISNULL(D.[FirstName], '')) + ' ' + RTRIM(ISNULL(D.[LastName], '')),
				DR.[RelationShipName],
				Max(B.Percentage)
		FROM	DataOutESO DO
				INNER JOIN Persons66 P								ON	P.[mapJobsID] 		= 	DO.[mapJobsID]
																	AND	P.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN Dependents66	AS D						ON 	D.[mapJobsID]		= 	P.[mapJobsID]
																	AND	D.[PersonsID]		= 	P.[PersonsID]	
				INNER JOIN BeneficiaryCoveragePercents50	AS B	ON 	B.[mapJobsID]		= 	P.[mapJobsID]
																	AND	B.[PersonsID]		= 	P.[PersonsID]
																	AND	B.[DependentsID]	= 	D.[DependentsID]
																	AND	B.[IsPrimary] 		= 	0		--0 Primary beneficiary
				INNER JOIN camEmployerDependentRelation  DR			ON	DR.[EmployersID]	= 	P.[EmployersID]
																	AND	DR.[eeDependentRelationID]	= D.[eeDependentRelationID]
		WHERE 	P.[mapJobsID] = @intJobsID
		GROUP BY
				P.[PersonsID],
				D.[DependentsID],
				D.SSN,
				RTRIM(ISNULL(D.[LastName], '')) + ' ' + RTRIM(ISNULL(D.[FirstName], '')),
				RTRIM(ISNULL(D.[FirstName], '')) + ' ' + RTRIM(ISNULL(D.[LastName], '')),
				DR.[RelationShipName]


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Load #Beneficiary IsPrimary = 0 ', 1, -1, @@ERROR


-- Loop through records and set the Sort Order
declare @i int

set @i = 1

SET @varLogMsg = '#Beneficiary Table updated'

while @i <= 7
	begin
		update 	t
		set 	DepOrder = @i
		from 	#Beneficiary0 t
				join 	(
							select 	t.PersonsID, 
									min(t.[LastFirstName]) as LastFirstNameMin
							from 	#Beneficiary0 t
							where 	t.DepOrder is null
							group by 
									t.PersonsID
						) as a
					on 	t.PersonsID 	= 	a.PersonsID
					and t.LastFirstName = 	a.LastFirstNameMin
		set @i = @i + 1
	end


							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
	UPDATED the Dependent Fields with the data in the #Beneficiary temp table.
*************************************************************************/
SET @varLogMsg = 'UPDATED the Dependent Fields with the data in the #Beneficiary temp table.'


UPDATE 	DO
SET	
		[MiscField16] 	= LEFT(t1.FirstLastName, 30),
		[MiscField40] 	= Case
							When t1.Relation = 'Miscellaneous (Charity and Trust)'
								Then 'Charity/Trust'
							Else LEFT(t1.Relation, 30)
						  End,
		[MiscField64]	= t1.Percentage,
		[MiscField81]	= t1.DependentSSN,

		[MiscField17] 	= LEFT(t2.FirstLastName, 30),
		[MiscField41] 	= Case
							When t2.Relation = 'Miscellaneous (Charity and Trust)'
								Then 'Charity/Trust'
							Else LEFT(t2.Relation, 30)
						  End,
		[MiscField65]	= t2.Percentage,
		[MiscField82]	= t2.DependentSSN,

		[MiscField18] 	= LEFT(t3.FirstLastName, 30),
		[MiscField42] 	= Case
							When t3.Relation = 'Miscellaneous (Charity and Trust)'
								Then 'Charity/Trust'
							Else LEFT(t3.Relation, 30)
						  End,
		[MiscField66]	= t3.Percentage,
		[MiscField83]	= t3.DependentSSN,

		[MiscField19] 	= LEFT(t4.FirstLastName, 30),
		[MiscField43] 	= Case
							When t4.Relation = 'Miscellaneous (Charity and Trust)'
								Then 'Charity/Trust'
							Else LEFT(t4.Relation, 30)
						  End,
		[MiscField67]	= t4.Percentage,
		[MiscField84]	= t4.DependentSSN,

		[MiscField20] 	= LEFT(t5.FirstLastName, 30),
		[MiscField44] 	= Case
							When t5.Relation = 'Miscellaneous (Charity and Trust)'
								Then 'Charity/Trust'
							Else LEFT(t5.Relation, 30)
						  End,
		[MiscField68]	= t5.Percentage,
		[MiscField85]	= t5.DependentSSN
FROM	DataOutESO AS DO
		left outer join #Beneficiary0 t1	on 	DO.PersonsID 	= 	t1.PersonsID
										and t1.DepOrder 	= 	1
		left outer join #Beneficiary0 t2	on 	DO.PersonsID 	= 	t2.PersonsID
										and t2.DepOrder 	= 	2
		left outer join #Beneficiary0 t3	on 	DO.PersonsID 	= 	t3.PersonsID
										and t3.DepOrder 	= 	3
		left outer join #Beneficiary0 t4	on 	DO.PersonsID 	= 	t4.PersonsID
										and t4.DepOrder 	= 	4
		left outer join #Beneficiary0 t5	on 	DO.PersonsID 	= 	t5.PersonsID
										and t5.DepOrder 	= 	5
							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


-- clean up 
DROP TABLE #Beneficiary0

/************************************************************************* 
  Populate Misc Fields - Beneficiaries - IsPrimary = 1
*************************************************************************/ 
-- Create Temp Table to hold Beneficiary Data
create table #Beneficiary1 
	(
	PersonsID 		int,
	DependentsID 	int,
	DependentSSN    varchar(50),
	LastFirstName 	varchar(101),
	FirstLastName 	varchar(101),
	Relation 		varchar(50),
	Percentage 		decimal(18,2) 	NULL,
	DepOrder 		int 			NULL
	)

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'create temp table #Beneficiary ', 1, -1, @@ERROR

-- Fill the Temp Table 
INSERT 	INTO #Beneficiary1	
		(
		PersonsID,
		DependentsID,
		DependentSSN,
		LastFirstName,
		FirstLastName,
		Relation,
		Percentage
		)
		select 	distinct
				P.PersonsID,
				D.DependentsID,
				D.SSN,
				RTRIM(ISNULL(D.[LastName], '')) + ' ' + RTRIM(ISNULL(D.[FirstName], '')),
				RTRIM(ISNULL(D.[FirstName], '')) + ' ' + RTRIM(ISNULL(D.[LastName], '')),
				DR.[RelationShipName],
				Max(B.Percentage)
		FROM	DataOutESO DO
				INNER JOIN Persons66 P								ON	P.[mapJobsID] 		= 	DO.[mapJobsID]
																	AND	P.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN Dependents66	AS D						ON 	D.[mapJobsID]		= 	P.[mapJobsID]
																	AND	D.[PersonsID]		= 	P.[PersonsID]	
				INNER JOIN BeneficiaryCoveragePercents50	AS B	ON 	B.[mapJobsID]		= 	P.[mapJobsID]
																	AND	B.[PersonsID]		= 	P.[PersonsID]
																	AND	B.[DependentsID]	= 	D.[DependentsID]
																	AND	B.[IsPrimary] 		= 	1		--1 Secondary beneficiary
				INNER JOIN camEmployerDependentRelation  DR			ON	DR.[EmployersID]	= 	P.[EmployersID]
																	AND	DR.[eeDependentRelationID]	= D.[eeDependentRelationID]
		WHERE 	P.[mapJobsID] = @intJobsID
		GROUP BY
				P.[PersonsID],
				D.[DependentsID],
				D.SSN,
				RTRIM(ISNULL(D.[LastName], '')) + ' ' + RTRIM(ISNULL(D.[FirstName], '')),
				RTRIM(ISNULL(D.[FirstName], '')) + ' ' + RTRIM(ISNULL(D.[LastName], '')),
				DR.[RelationShipName]


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Load #Beneficiary IsPrimary = 0 ', 1, -1, @@ERROR


-- Loop through records and set the Sort Order

set @i = 1

SET @varLogMsg = '#Beneficiary Table updated'

while @i <= 7
	begin
		update 	t
		set 	DepOrder = @i
		from 	#Beneficiary1 t
				join 	(
							select 	t.PersonsID, 
									min(t.[LastFirstName]) as LastFirstNameMin
							from 	#Beneficiary1 t
							where 	t.DepOrder is null
							group by 
									t.PersonsID
						) as a
					on 	t.PersonsID 	= 	a.PersonsID
					and t.LastFirstName = 	a.LastFirstNameMin
		set @i = @i + 1
	end


							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
	UPDATED the Dependent Fields with the data in the #Beneficiary temp table.
*************************************************************************/
SET @varLogMsg = 'UPDATED the Dependent Fields with the data in the #Beneficiary temp table.'


UPDATE 	DO
SET	
		[MiscField28] 	= LEFT(t1.FirstLastName, 30),
		[MiscField52] 	= Case
							When t1.Relation = 'Miscellaneous (Charity and Trust)'
								Then 'Charity/Trust'
							Else LEFT(t1.Relation, 20)
						  End,
		[MiscField76]	= t1.Percentage,
		[MiscField86]	= t1.DependentSSN,

		[MiscField29] 	= LEFT(t2.FirstLastName, 30),
		[MiscField53] 	= Case
							When t2.Relation = 'Miscellaneous (Charity and Trust)'
								Then 'Charity/Trust'
							Else LEFT(t2.Relation, 20)
						  End,
		[MiscField77]	= t2.Percentage,
		[MiscField87]	= t2.DependentSSN,

		[MiscField30] 	= LEFT(t3.FirstLastName, 30),
		[MiscField54] 	= Case
							When t3.Relation = 'Miscellaneous (Charity and Trust)'
								Then 'Charity/Trust'
							Else LEFT(t3.Relation, 20)
						  End,
		[MiscField78]	= t3.Percentage,
		[MiscField88]	= t3.DependentSSN,

		[MiscField31] 	= LEFT(t4.FirstLastName, 30),
		[MiscField55] 	= Case
							When t4.Relation = 'Miscellaneous (Charity and Trust)'
								Then 'Charity/Trust'
							Else LEFT(t4.Relation, 20)
						  End,
		[MiscField79]	= t4.Percentage,
		[MiscField89]	= t4.DependentSSN,

		[MiscField32] 	= LEFT(t5.FirstLastName, 30),
		[MiscField56] 	= Case
							When t5.Relation = 'Miscellaneous (Charity and Trust)'
								Then 'Charity/Trust'
							Else LEFT(t5.Relation, 20)
						  End,
		[MiscField80]	= t5.Percentage,
		[MiscField90]	= t5.DependentSSN
FROM	DataOutESO AS DO
		left outer join #Beneficiary1 t1	on 	DO.PersonsID 	= 	t1.PersonsID
										and t1.DepOrder 	= 	1
		left outer join #Beneficiary1 t2	on 	DO.PersonsID 	= 	t2.PersonsID
										and t2.DepOrder 	= 	2
		left outer join #Beneficiary1 t3	on 	DO.PersonsID 	= 	t3.PersonsID
										and t3.DepOrder 	= 	3
		left outer join #Beneficiary1 t4	on 	DO.PersonsID 	= 	t4.PersonsID
										and t4.DepOrder 	= 	4
		left outer join #Beneficiary1 t5	on 	DO.PersonsID 	= 	t5.PersonsID
										and t5.DepOrder 	= 	5
							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


-- clean up 
DROP TABLE #Beneficiary1


/*************************************************************************
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions'
							

EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID
								
	

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg



/*************************************************************************
BUSINESS RULE
*************************************************************************/
SET @varLogMsg = 'Business Rules'

/*
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc29'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc30'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc31'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc32'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc33'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc34'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc35'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc36'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc37'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc38'


EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc45'	

EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc46'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc47'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc48'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc49'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc50'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutPERAS21UnumESO', 'Misc51'
*/

--QC #3593
--EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutESO', 'MiscField2', '.', '', 0
--EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutESO', 'MiscField3', '.', '', 0
--EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutESO', 'MiscField4', '.', '', 0
--EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutESO', 'MiscField5', '.', '', 0
--EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutESO', 'MiscField7', '.', '', 0
--EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'BirthDate',					999, 	0



IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
				Flag the New Records with a N
		*********************************************/
		SET @varLogMsg = 'sp_Change_Mark_New_Records'
		
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 0,
											@intAddBackChange	= 0
											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

		
		SET @varLogMsg = 'Track Changes Logic'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	END

RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Error at ' + @varLogMsg
			ELSE 'General Error at #' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
