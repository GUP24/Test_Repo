CREATE PROCEDURE stage.sp_JobLogic_USM_S20_ESO_Confirmation_Mailer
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
Purpose :	This Proc will run Job specific logic for the Proprietary data feed from
			Campus to ESO for USM Confirmation Mailers

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Gopala					07/10/2007		Created per TD #2411 (BAEDI) 

History:	


Notes:		

Sample:

DECLARE		@intEmployersID		int
DECLARE		@intJobsID			int
DECLARE		@intLogLoadID		int
DECLARE		@intTestMode		int
DECLARE		@intAuditMode		int
DECLARE		@intTrackChanges	int

SET 		@intEmployersID		= 84
SET			@intJobsID 			= 1072
SET			@intLogLoadID 		= -1
SET			@intTestMode 		= 1
SET			@intAuditMode		= 0
SET			@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_USM_S20_ESO_Confirmation_Mailer]	@intEmployersID, 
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
DECLARE @dtePlanStartDate		datetime

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 84
	SET		@intJobsID 			= 1072
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_USM_S20_ESO_Confirmation_Mailer'

SET @dtePlanStartDate = cast('4-1-2006' as datetime)

/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1
							
SET @varLogMsg = 'Dynamic Mapping'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
		Additional Mapping (if any)
*************************************************************************/



/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID
								
	
SET @varLogMsg = 'Conversions'
							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
BUSINESS RULE
*************************************************************************/

--EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutUSMS20ConfirmationMailerESO', 'EE_Birth_Date',	101
--EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutUSMS20ConfirmationMailerESO', 'EE_Hire_Date', 101
--EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutUSMS20ConfirmationMailerESO', 'EE_Salary'


SET @varLogMsg = 'Business Rules'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
		EE_Country
*************************************************************************/
UPDATE	DO
SET		[EE_Country] = 
			CASE
				WHEN [EE_State] IN ('AB', 'BC', 'MB', 'NL', 'NT', 'NS', 'NU', 'ON', 'PE', 'QC', 'SK', 'YT') THEN 'CANADA'
				WHEN [EE_State] = 'FC' THEN Upper([EE_Country])
				ELSE 'USA'
			END
FROM	DataOutUSMS20ConfirmationMailerESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'EE Country Logic', 1

/*************************************************************************
		Misc fields 73-78
*************************************************************************/
UPDATE	DO
SET		[Misc73] = PC.Volume,
		[Misc74] = PC.PayPeriodCostPost
FROM	DataOutUSMS20ConfirmationMailerESO AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	= 	'14'
		INNER JOIN camOptions		AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
											AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Misc 73', 1


UPDATE	DO
SET		[Misc75] = PC.Volume
FROM	DataOutUSMS20ConfirmationMailerESO AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	= 	'16'
		INNER JOIN camOptions		AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
											AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Misc 75', 1

UPDATE	DO
SET		[Misc76] = PC.PayPeriodCostPost
FROM	DataOutUSMS20ConfirmationMailerESO AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	= 	'16'
		INNER JOIN camOptions		AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
											AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Misc 76', 1


UPDATE	DO
SET		[Misc77] = PC.Volume
FROM	DataOutUSMS20ConfirmationMailerESO AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	= 	'18'
		INNER JOIN camOptions		AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
											AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Misc 77', 1

UPDATE	DO
SET		[Misc78] = PC.PayPeriodCostPost
FROM	DataOutUSMS20ConfirmationMailerESO AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	= 	'18'
		INNER JOIN camOptions		AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
											AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Misc 78', 1
	
	
/*************************************************************************
		Misc fields 79-80
*************************************************************************/
UPDATE	DO
SET		[Misc79] = 	CASE 
						WHEN OPT.[EmployerKey] = '1' THEN '90 Days' 
						ELSE '365 Days'
					END	
FROM	DataOutUSMS20ConfirmationMailerESO AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	= 	'6'
		INNER JOIN camOptions		AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
											AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Misc 79', 1

UPDATE	DO
SET		[Misc80] = PC.PayPeriodCostPost
FROM	DataOutUSMS20ConfirmationMailerESO AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	= 	'6'
		INNER JOIN camOptions		AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
											AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Misc 80', 1


/*************************************************************************
		Misc fields 1-12
*************************************************************************/
-- Create Temp Table to hold Beneficiary Data
create table #Beneficiary 
	(
	PersonsID 		int,
	DependentsID 	int,
	LastFirstName 	varchar(101),
	FirstLastName 	varchar(101),
	Relation 		varchar(50),
	Percentage 		decimal(18,2) 	NULL,
	DepOrder 		int 			NULL
	)

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'create temp table #Beneficiary ', 1, -1, @@ERROR

-- Fill the Temp Table 
INSERT 	INTO #Beneficiary	
		(
		PersonsID,
		DependentsID,
		LastFirstName,
		FirstLastName,
		Relation,
		Percentage
		)
		select 	distinct
				P.PersonsID,
				D.DependentsID,
				RTRIM(ISNULL(D.[LastName], '')) + ' ' + RTRIM(ISNULL(D.[FirstName], '')),
				RTRIM(ISNULL(D.[FirstName], '')) + ' ' + RTRIM(ISNULL(D.[LastName], '')),
				DR.[RelationShipName],
				Max(B.Percentage)
		FROM	DataOutUSMS20ConfirmationMailerESO DO
				INNER JOIN Persons50 P								ON	P.[mapJobsID] 		= 	DO.[mapJobsID]
																	AND	P.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN Dependents50	AS D						ON 	D.[mapJobsID]		= 	P.[mapJobsID]
																	AND	D.[PersonsID]		= 	P.[PersonsID]	
																	AND D.[IsBeneficiary]	in (1,3)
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
				RTRIM(ISNULL(D.[LastName], '')) + ' ' + RTRIM(ISNULL(D.[FirstName], '')),
				RTRIM(ISNULL(D.[FirstName], '')) + ' ' + RTRIM(ISNULL(D.[LastName], '')),
				DR.[RelationShipName]


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Load #Beneficiary IsPrimary = 0 ', 1, -1, @@ERROR


-- Loop through records and set the Sort Order
declare @i int

set @i = 1

SET @varLogMsg = '#Beneficiary Table updated'

while @i <= 12
	begin
		update 	t
		set 	DepOrder = @i
		from 	#Beneficiary t
				join 	(
							select 	t.PersonsID, 
									min(t.[LastFirstName]) as LastFirstNameMin
							from 	#Beneficiary t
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
		[Misc1] 	= LEFT(t1.FirstLastName, 30),
		[Misc25] 	= LEFT(t1.Relation, 30),
		[Misc49]	= t1.Percentage,

		[Misc2] 	= LEFT(t2.FirstLastName, 30),
		[Misc26] 	= LEFT(t2.Relation, 30),
		[Misc50]	= t2.Percentage,

		[Misc3] 	= LEFT(t3.FirstLastName, 30),
		[Misc27] 	= LEFT(t3.Relation, 30),
		[Misc51]	= t3.Percentage,

		[Misc4] 	= LEFT(t4.FirstLastName, 30),
		[Misc28] 	= LEFT(t4.Relation, 30),
		[Misc52]	= t4.Percentage,

		[Misc5] 	= LEFT(t5.FirstLastName, 30),
		[Misc29] 	= LEFT(t5.Relation, 30),
		[Misc53]	= t5.Percentage,

		[Misc6] 	= LEFT(t6.FirstLastName, 30),
		[Misc30] 	= LEFT(t6.Relation, 30),
		[Misc54]	= t6.Percentage,

		[Misc7] 	= LEFT(t7.FirstLastName, 30),
		[Misc31] 	= LEFT(t7.Relation, 30),
		[Misc55]	= t7.Percentage,
		
		[Misc8] 	= LEFT(t8.FirstLastName, 30),
		[Misc32] 	= LEFT(t8.Relation, 30),
		[Misc56]	= t8.Percentage,

		[Misc9] 	= LEFT(t9.FirstLastName, 30),
		[Misc33] 	= LEFT(t9.Relation, 30),
		[Misc57]	= t9.Percentage,

		[Misc10] 	= LEFT(t10.FirstLastName, 30),
		[Misc34] 	= LEFT(t10.Relation, 30),
		[Misc58]	= t10.Percentage,

		[Misc11] 	= LEFT(t11.FirstLastName, 30),
		[Misc35] 	= LEFT(t11.Relation, 30),
		[Misc59]	= t11.Percentage,

		[Misc12] 	= LEFT(t12.FirstLastName, 30),
		[Misc36] 	= LEFT(t12.Relation, 30),
		[Misc60]	= t12.Percentage

FROM	DataOutUSMS20ConfirmationMailerESO AS DO
		left outer join #Beneficiary t1	on 	DO.PersonsID 		= 	t1.PersonsID
										and t1.DepOrder 		= 	1
		left outer join #Beneficiary t2	on 	DO.PersonsID 		= 	t2.PersonsID
										and t2.DepOrder 		= 	2
		left outer join #Beneficiary t3	on 	DO.PersonsID 		= 	t3.PersonsID
										and t3.DepOrder 		= 	3
		left outer join #Beneficiary t4	on 	DO.PersonsID 		= 	t4.PersonsID
										and t4.DepOrder 		= 	4
		left outer join #Beneficiary t5	on 	DO.PersonsID 		= 	t5.PersonsID
										and t5.DepOrder 		= 	5
		left outer join #Beneficiary t6	on 	DO.PersonsID 		= 	t6.PersonsID
										and t6.DepOrder 		= 	6
		left outer join #Beneficiary t7	on 	DO.PersonsID 		= 	t7.PersonsID
										and t7.DepOrder 		= 	7
		left outer join #Beneficiary t8	on 	DO.PersonsID 		= 	t8.PersonsID
										and t8.DepOrder 		= 	8
		left outer join #Beneficiary t9	on 	DO.PersonsID 		= 	t9.PersonsID
										and t9.DepOrder 		= 	9
		left outer join #Beneficiary t10	on 	DO.PersonsID 	= 	t10.PersonsID
										and t10.DepOrder 		= 	10
		left outer join #Beneficiary t11	on 	DO.PersonsID 	= 	t11.PersonsID
										and t11.DepOrder 		= 	11
		left outer join #Beneficiary t12	on 	DO.PersonsID 	= 	t12.PersonsID
										and t12.DepOrder 		= 	12

							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


-- clean up 
DROP TABLE #Beneficiary


/*

-- NEW For 2007 -- Contingent Beneficiary
-- 
*/
-- Create Temp Table to hold Beneficiary Data
create table #CBeneficiary (
	PersonsID int,
	DependentsID int,
	DepLastFirstName varchar(200),
	DepFirstLastName varchar(200),
	DepRelation varchar(50),
	BenPercentage decimal(18,2) NULL,
	DepOrder int NULL
)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'create table #Beneficiary ', 1, -1, @@ERROR
	
	

SET @varLogMsg = 'Filled temp beneficiary table'

-- Fill the Temp Table 
insert into #CBeneficiary	(
	PersonsID,
	DependentsID,
	DepLastFirstName,
	DepFirstLastName,
	DepRelation,
	BenPercentage
	)
	select distinct
		P.PersonsID,
		D.DependentsID,
		RTRIM(D.LastName) + ' ' + RTRIM(D.FirstName),
		RTRIM(D.FirstName) + ' ' + RTRIM(D.LastName),
		DR.[RelationShipName],
		Max(B.Percentage)
		FROM	DataOutUSMS20ConfirmationMailerESO DO
		INNER JOIN Persons50 P
			ON	P.[mapJobsID] = DO.[mapJobsID]
			AND	P.[mapEmployersID] = DO.[mapEmployersID]
			AND	P.[PersonsID] = DO.[PersonsID]
		INNER JOIN Dependents50	AS D						
			ON 	D.[mapJobsID]		= P.[mapJobsID]
			AND	D.[EmployersID]		= P.[EmployersID]
			AND	D.[PersonsID]		= P.[PersonsID]
			AND D.[IsBeneficiary]	in (1,3)
		INNER JOIN BeneficiaryCoveragePercents50	AS B						
			ON 	B.[mapJobsID]		= P.[mapJobsID]
			AND	B.[EmployersID]		= P.[EmployersID]
			AND	B.[PersonsID]		= P.[PersonsID]
			AND	B.[DependentsID]	= D.[DependentsID]
		INNER JOIN camEmployerDependentRelation  DR	
			ON	DR.[EmployersID]			= P.[EmployersID]
			AND	DR.[eeDependentRelationID]	= D.[eeDependentRelationID]
		WHERE 	P.[mapJobsID] 		= @intJobsID
		AND		B.[IsPrimary] 		= 1		--1 ContingentPrimary beneficiary
		GROUP BY
			P.PersonsID,
			D.DependentsID,
			RTRIM(D.LastName) + ' ' + RTRIM(D.FirstName),
			RTRIM(D.FirstName) + ' ' + RTRIM(D.LastName),
			DR.[RelationShipName]
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Load #Beneficiary IsPrimary = 0 ', 1, -1, @@ERROR
	
IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


-- Loop through records and set the Sort Order

set @i = 1

SET @varLogMsg = '#Beneficiary Table updated'

while @i <=12
	begin
		update 	t
		set 	DepOrder = @i
		from 	#CBeneficiary t
				join 	(
							select 	t.PersonsID, min(t.DepLastFirstName) as DepLastFirstNameMin
							from 	#CBeneficiary t
							where 	t.DepOrder is null
							group by 
									t.PersonsID
						) as a
					on 	t.PersonsID 	= 	a.PersonsID
					and t.DepLastFirstName 	= 	a.DepLastFirstNameMin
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
		[Misc13] 	= LEFT(t1.DepFirstLastName,30),
		[Misc37] 	= LEFT(t1.DepRelation,30),
		[Misc61]	= t1.BenPercentage,

		[Misc14] 	= LEFT(t2.DepFirstLastName,30),
		[Misc38] 	= LEFT(t2.DepRelation,30),
		[Misc62]	= t2.BenPercentage,

		[Misc15] 	= LEFT(t3.DepFirstLastName,30),
		[Misc39] 	= LEFT(t3.DepRelation,30),
		[Misc63]	= t3.BenPercentage,

		[Misc16] 	= LEFT(t4.DepFirstLastName,30),
		[Misc40] 	= LEFT(t4.DepRelation,30),
		[Misc64]	= t4.BenPercentage,

		[Misc17] 	= LEFT(t5.DepFirstLastName,30),
		[Misc41] 	= LEFT(t5.DepRelation,30),
		[Misc65]	= t5.BenPercentage,

		[Misc18] 	= LEFT(t6.DepFirstLastName,30),
		[Misc42] 	= LEFT(t6.DepRelation,30),
		[Misc66]	= t6.BenPercentage,

		[Misc19] 	= LEFT(t7.DepFirstLastName,30),
		[Misc43] 	= LEFT(t7.DepRelation,30),
		[Misc67]	= t7.BenPercentage,

		[Misc20] 	= LEFT(t8.DepFirstLastName,30),
		[Misc44] 	= LEFT(t8.DepRelation,30),
		[Misc68]	= t8.BenPercentage,

		[Misc21] 	= LEFT(t9.DepFirstLastName,30),
		[Misc45] 	= LEFT(t9.DepRelation,30),
		[Misc69]	= t9.BenPercentage,

		[Misc22] 	= LEFT(t10.DepFirstLastName,30),
		[Misc46] 	= LEFT(t10.DepRelation,30),
		[Misc70]	= t10.BenPercentage,
		
		[Misc23] 	= LEFT(t11.DepFirstLastName,30),
		[Misc47] 	= LEFT(t11.DepRelation,30),
		[Misc71]	= t11.BenPercentage,
		
		[Misc24] 	= LEFT(t12.DepFirstLastName,30),
		[Misc48] 	= LEFT(t12.DepRelation,30),
		[Misc72]	= t12.BenPercentage
		
	from 	DataOutUSMS20ConfirmationMailerESO DO
	left outer join #CBeneficiary t1
			on DO.PersonsID = t1.PersonsID
			and t1.DepOrder = 1
	left outer join #CBeneficiary t2
			on DO.PersonsID = t2.PersonsID
			and t2.DepOrder = 2
	left outer join #CBeneficiary t3
			on DO.PersonsID = t3.PersonsID
			and t3.DepOrder = 3
	left outer join #CBeneficiary t4
			on DO.PersonsID = t4.PersonsID
			and t4.DepOrder = 4
	left outer join #CBeneficiary t5
			on DO.PersonsID = t5.PersonsID
			and t5.DepOrder = 5
	left outer join #CBeneficiary t6
			on DO.PersonsID = t6.PersonsID
			and t6.DepOrder = 6
	left outer join #CBeneficiary t7
			on DO.PersonsID = t7.PersonsID
			and t7.DepOrder = 7
	left outer join #CBeneficiary t8
			on DO.PersonsID = t8.PersonsID
			and t8.DepOrder = 8
	left outer join #CBeneficiary t9
			on DO.PersonsID = t9.PersonsID
			and t9.DepOrder = 9
	left outer join #CBeneficiary t10
			on DO.PersonsID = t10.PersonsID
			and t10.DepOrder = 10
	left outer join #CBeneficiary t11
			on DO.PersonsID = t11.PersonsID
			and t11.DepOrder = 11		
	left outer join #CBeneficiary t12
			on DO.PersonsID = t12.PersonsID
			and t12.DepOrder = 12			
			

							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

-- clean up 
drop table #CBeneficiary


/*************************************************************************
		Business Rules
*************************************************************************/	
/*
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutUSMS20ConfirmationMailerESO', 'Misc73'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutUSMS20ConfirmationMailerESO', 'Misc74'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutUSMS20ConfirmationMailerESO', 'Misc75'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutUSMS20ConfirmationMailerESO', 'Misc76'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutUSMS20ConfirmationMailerESO', 'Misc77'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutUSMS20ConfirmationMailerESO', 'Misc78'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutUSMS20ConfirmationMailerESO', 'Misc80'
*/
/*************************************************************************
		Format Volume  to include commas
*************************************************************************/
SET @varLogMsg = 'Format Misc fields'

UPDATE 	DO
SET		[Misc73]  = left(replace(convert(varchar(15), cast([Misc73] as money), 1) ,'.',''),len(convert(varchar(15), cast([Misc73] as money), 1))-3),
		[Misc75]  = left(replace(convert(varchar(15), cast([Misc75] as money), 1) ,'.',''),len(convert(varchar(15), cast([Misc75] as money), 1))-3),
		[Misc77]  = left(replace(convert(varchar(15), cast([Misc77] as money), 1) ,'.',''),len(convert(varchar(15), cast([Misc77] as money), 1))-3)
FROM	DataOutUSMS20ConfirmationMailerESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID


UPDATE 	DO
SET		[Misc74]  = (convert(varchar(15), cast(misc74 as money), 1)),
		[Misc76]  = (convert(varchar(15), cast(misc76 as money), 1)),
		[Misc78]  = (convert(varchar(15), cast(misc78 as money), 1)),
		[Misc80]  = (convert(varchar(15), cast(misc80 as money), 1))
FROM	DataOutUSMS20ConfirmationMailerESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
		Create table to save age as of Plan Year Start Date
*************************************************************************/	
/*
CREATE TABLE #Ages
(
	PersonsID int NOT NULL,
	Age		int NULL
)

INSERT INTO #Ages 
SELECT 	DO.[PersonsID], dbo.CalcAge(Cast(DO.[EE_Birth_Date] as datetime), @dtePlanStartDate)
FROM	DataOutUSMS20ConfirmationMailerESO DO
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, '#Ages Table Populated', 1
*/
/*************************************************************************
		Create table to hold Rates
*************************************************************************/
/*
CREATE TABLE #Rates
(
	AgeMin		int NULL,
	AgeMax		int NULL,
	NonTobacco		float NULL,
	Tobacco		float NULL
	
)	

Insert into #Rates
SELECT 0,	24,		0.258,	0.462 	UNION ALL
SELECT 25,	29,		0.309,	0.526	UNION ALL
SELECT 30,	34,		0.411,	0.669 	UNION ALL
SELECT 35,	39,		0.466,	1.015 	UNION ALL
SELECT 40,	44,		0.618,	1.546 	UNION ALL
SELECT 45,	49,		0.905,	2.451 	UNION ALL
SELECT 50,	54,		1.643,	4.112 	UNION ALL
SELECT 55,	59,		3.369,	5.769 	UNION ALL
SELECT 60,	64,		5.308,	8.529 	UNION ALL
SELECT 65,	69,		9.462,	14.169 	UNION ALL
SELECT 70,	74,		17.229,	24.886 	UNION ALL
SELECT 75,	200,	35.225,	45.448
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, '#Rates Table Populated', 1
*/

/*************************************************************************
		Update Rates in Misc Fields
*************************************************************************/
/*
UPDATE	DO
SET		DO.[Misc1] = R.[Tobacco],
		DO.[Misc2] = R.[NonTobacco]
FROM	#Rates R, 
		DataOutUSMS20ConfirmationMailerESO DO
			INNER JOIN	#Ages 	A 	
				ON 	A.[PersonsID] = DO.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		A.[Age] BETWEEN R.[AgeMin] AND R.[AgeMax]
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update Rates in Misc Fields', 1


DROP TABLE #Rates
DROP TABLE #Ages
*/



/*************************************************************************
HEADER / TRAILER
*************************************************************************/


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
