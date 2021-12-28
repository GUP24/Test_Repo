CREATE PROCEDURE stage.sp_ESO_JobLogic_CVS_Caremark_S20_ESO_Confirmation_Mailers
( 
	@intEmployersID  	as int, 
	@intJobsID    		as int, 
	@intLogLoadID  		as int, 
	@intTestMode  		as int, 
	@intAuditMode  		as int, 
	@intTrackChanges	as int 
) 

AS

/******************************************************************
Purpose :	This Proc will run Job specific logic for the Proprietary data feed from **Employer** to **Carrier**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Gopala						01/12/2010	QC #3724

History:	Gopala						02/12/2010	QC #3733 Modified 
										Added logic to fix a condition where multiple dependents have the
										exact same name.


Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= xx
SET		@intJobsID 			= xxx
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_ESO_JobLogic_CVS_Caremark_S20_ESO_Confirmation_Mailers]	@intEmployersID, 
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

	SET 	@intEmployersID		= 131
	SET		@intJobsID 			= 1372
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_ESO_JobLogic_CVS_Caremark_S20_ESO_Confirmation_Mailers'

/*************************************************************************
		Additional Mapping (if any)
*************************************************************************/

/*************************************************************************
		Begin Beneficiary Mapping Product 13 - IsPrimary = 0
*************************************************************************/

-- Create Temp Table to hold Beneficiary Data
create table #Beneficiary13 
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
INSERT 	INTO #Beneficiary13	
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
				CASE D.[eeDependentRelationID]
					WHEN 23 THEN 'CHILD'
					WHEN 8  THEN 'DOMESTIC PARTNER'
					WHEN 2  THEN 'SPOUSE'
					WHEN 37 THEN 'PARENT'
					ELSE 'OTHER'
				END,
--				DR.[RelationShipName],
				Max(B.Percentage)
		FROM	DataOutESO DO
				INNER JOIN Persons66 P								ON	P.[mapJobsID] 		= 	DO.[mapJobsID]
																	AND	P.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN Dependents66	AS D						ON 	D.[mapJobsID]		= 	P.[mapJobsID]
																	AND	D.[PersonsID]		= 	P.[PersonsID]	

				INNER JOIN PersoncoverageCampus 					AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
																	AND	PC.[PersonsID]				=	DO.[PersonsID]
				INNER JOIN camProducts 								AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
																	AND	PROD.[ProductsID]			=	PC.[ProductsID]
																	AND	PROD.[EmployerKey]			= 	'13'
				INNER JOIN camOptions								AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
																	AND	OPT.[ProductsID]			=	PC.[ProductsID]
																	AND	OPT.[OptionsID]				=	PC.[OptionsID]
																	AND	OPT.[OptOutFlag]			=	0

				INNER JOIN BeneficiaryCoveragePercents50	AS B	ON 	B.[mapJobsID]		= 	P.[mapJobsID]
																	AND	B.[PersonsID]		= 	P.[PersonsID]
																	AND	B.[DependentsID]	= 	D.[DependentsID]
																	AND B.[ProductsID]		=	PC.[ProductsID]
																	AND	B.[IsPrimary] 		= 	0		--0 Primary beneficiary
				INNER JOIN camEmployerDependentRelation  DR			ON	DR.[EmployersID]	= 	P.[EmployersID]
																	AND	DR.[eeDependentRelationID]	= D.[eeDependentRelationID]
		WHERE 	P.[mapJobsID] = @intJobsID
		GROUP BY
				P.[PersonsID],
				D.[DependentsID],
				RTRIM(ISNULL(D.[LastName], '')) + ' ' + RTRIM(ISNULL(D.[FirstName], '')),
				RTRIM(ISNULL(D.[FirstName], '')) + ' ' + RTRIM(ISNULL(D.[LastName], '')),
				D.[eeDependentRelationID]


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Load #Beneficiary IsPrimary = 0 ', 1, -1, @@ERROR


-- Loop through records and set the Sort Order
declare @i int

set @i = 1

SET @varLogMsg = '#Beneficiary Table updated'

while @i <= 5
	begin
		update 	t
		set 	DepOrder = @i
		from 	#Beneficiary13 t
				join 	(
							select 	t.PersonsID, 
									min(t.[LastFirstName] + cast(t.dependentsid as varchar(10))) as LastFirstNameMin --#3733
							from 	#Beneficiary13 t
							where 	t.DepOrder is null
							group by 
									t.PersonsID
						) as a
					on 	t.PersonsID 	= 	a.PersonsID
					and t.LastFirstName + cast(t.dependentsid as varchar(10)) = 	a.LastFirstNameMin --#3733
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
		[MiscField11] 	= LEFT(t1.FirstLastName, 30),
		[MiscField41] 	= LEFT(t1.Relation, 30),
		[MiscField46]	= t1.Percentage,

		[MiscField12] 	= LEFT(t2.FirstLastName, 30),
		[MiscField42] 	= LEFT(t2.Relation, 30),
		[MiscField47]	= t2.Percentage,

		[MiscField13] 	= LEFT(t3.FirstLastName, 30),
		[MiscField43] 	= LEFT(t3.Relation, 30),
		[MiscField48]	= t3.Percentage,

		[MiscField14] 	= LEFT(t4.FirstLastName, 30),
		[MiscField44] 	= LEFT(t4.Relation, 30),
		[MiscField49]	= t4.Percentage,

		[MiscField15] 	= LEFT(t5.FirstLastName, 30),
		[MiscField45] 	= LEFT(t5.Relation, 30),
		[MiscField50]	= t5.Percentage
FROM	DataOutESO AS DO
		left outer join #Beneficiary13 t1	on 	DO.PersonsID 	= 	t1.PersonsID
										and t1.DepOrder 	= 	1
		left outer join #Beneficiary13 t2	on 	DO.PersonsID 	= 	t2.PersonsID
										and t2.DepOrder 	= 	2
		left outer join #Beneficiary13 t3	on 	DO.PersonsID 	= 	t3.PersonsID
										and t3.DepOrder 	= 	3
		left outer join #Beneficiary13 t4	on 	DO.PersonsID 	= 	t4.PersonsID
										and t4.DepOrder 	= 	4
		left outer join #Beneficiary13 t5	on 	DO.PersonsID 	= 	t5.PersonsID
										and t5.DepOrder 	= 	5
							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


-- clean up 
DROP TABLE #Beneficiary13

/*************************************************************************
		End Beneficiary Mapping Product 13  - IsPrimary = 0
*************************************************************************/

/*************************************************************************
		Begin Beneficiary Mapping Product 14  - IsPrimary = 0
*************************************************************************/

-- Create Temp Table to hold Beneficiary Data
create table #Beneficiary14 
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
INSERT 	INTO #Beneficiary14	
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
				CASE D.[eeDependentRelationID]
					WHEN 23 THEN 'CHILD'
					WHEN 8  THEN 'DOMESTIC PARTNER'
					WHEN 2  THEN 'SPOUSE'
					WHEN 37 THEN 'PARENT'
					ELSE 'OTHER'
				END,
--				DR.[RelationShipName],
				Max(B.Percentage)
		FROM	DataOutESO DO
				INNER JOIN Persons66 P								ON	P.[mapJobsID] 		= 	DO.[mapJobsID]
																	AND	P.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN Dependents66	AS D						ON 	D.[mapJobsID]		= 	P.[mapJobsID]
																	AND	D.[PersonsID]		= 	P.[PersonsID]	

				INNER JOIN PersoncoverageCampus 					AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
																	AND	PC.[PersonsID]				=	DO.[PersonsID]
				INNER JOIN camProducts 								AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
																	AND	PROD.[ProductsID]			=	PC.[ProductsID]
																	AND	PROD.[EmployerKey]			= 	'14'
				INNER JOIN camOptions								AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
																	AND	OPT.[ProductsID]			=	PC.[ProductsID]
																	AND	OPT.[OptionsID]				=	PC.[OptionsID]
																	AND	OPT.[OptOutFlag]			=	0

				INNER JOIN BeneficiaryCoveragePercents50	AS B	ON 	B.[mapJobsID]		= 	P.[mapJobsID]
																	AND	B.[PersonsID]		= 	P.[PersonsID]
																	AND	B.[DependentsID]	= 	D.[DependentsID]
																	AND B.[ProductsID]		=	PC.[ProductsID]
																	AND	B.[IsPrimary] 		= 	0		--0 Primary beneficiary
				INNER JOIN camEmployerDependentRelation  DR			ON	DR.[EmployersID]	= 	P.[EmployersID]
																	AND	DR.[eeDependentRelationID]	= D.[eeDependentRelationID]
		WHERE 	P.[mapJobsID] = @intJobsID
		GROUP BY
				P.[PersonsID],
				D.[DependentsID],
				RTRIM(ISNULL(D.[LastName], '')) + ' ' + RTRIM(ISNULL(D.[FirstName], '')),
				RTRIM(ISNULL(D.[FirstName], '')) + ' ' + RTRIM(ISNULL(D.[LastName], '')),
				D.[eeDependentRelationID]


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Load #Beneficiary IsPrimary = 0 ', 1, -1, @@ERROR


-- Loop through records and set the Sort Order

set @i = 1

SET @varLogMsg = '#Beneficiary Table updated'

while @i <= 5
	begin
		update 	t
		set 	DepOrder = @i
		from 	#Beneficiary14 t
				join 	(
							select 	t.PersonsID, 
									min(t.[LastFirstName] + cast(t.dependentsid as varchar(10))) as LastFirstNameMin --#3733
							from 	#Beneficiary14 t
							where 	t.DepOrder is null
							group by 
									t.PersonsID
						) as a
					on 	t.PersonsID 	= 	a.PersonsID
					and t.LastFirstName + cast(t.dependentsid as varchar(10)) = 	a.LastFirstNameMin --#3733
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
		[MiscField51] 	= LEFT(t1.Relation, 30),
		[MiscField56]	= t1.Percentage,

		[MiscField17] 	= LEFT(t2.FirstLastName, 30),
		[MiscField52] 	= LEFT(t2.Relation, 30),
		[MiscField57]	= t2.Percentage,

		[MiscField18] 	= LEFT(t3.FirstLastName, 30),
		[MiscField53] 	= LEFT(t3.Relation, 30),
		[MiscField58]	= t3.Percentage,

		[MiscField19] 	= LEFT(t4.FirstLastName, 30),
		[MiscField54] 	= LEFT(t4.Relation, 30),
		[MiscField59]	= t4.Percentage,

		[MiscField20] 	= LEFT(t5.FirstLastName, 30),
		[MiscField55] 	= LEFT(t5.Relation, 30),
		[MiscField60]	= t5.Percentage
FROM	DataOutESO AS DO
		left outer join #Beneficiary14 t1	on 	DO.PersonsID 	= 	t1.PersonsID
										and t1.DepOrder 	= 	1
		left outer join #Beneficiary14 t2	on 	DO.PersonsID 	= 	t2.PersonsID
										and t2.DepOrder 	= 	2
		left outer join #Beneficiary14 t3	on 	DO.PersonsID 	= 	t3.PersonsID
										and t3.DepOrder 	= 	3
		left outer join #Beneficiary14 t4	on 	DO.PersonsID 	= 	t4.PersonsID
										and t4.DepOrder 	= 	4
		left outer join #Beneficiary14 t5	on 	DO.PersonsID 	= 	t5.PersonsID
										and t5.DepOrder 	= 	5
							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


-- clean up 
DROP TABLE #Beneficiary14

/*************************************************************************
		End Beneficiary Mapping Product 14  - IsPrimary = 0
*************************************************************************/


/*************************************************************************
		Begin Beneficiary Mapping Product 8  - IsPrimary = 0
*************************************************************************/

-- Create Temp Table to hold Beneficiary Data
create table #Beneficiary8 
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
INSERT 	INTO #Beneficiary8	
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
				CASE D.[eeDependentRelationID]
					WHEN 23 THEN 'CHILD'
					WHEN 8  THEN 'DOMESTIC PARTNER'
					WHEN 2  THEN 'SPOUSE'
					WHEN 37 THEN 'PARENT'
					ELSE 'OTHER'
				END,
--				DR.[RelationShipName],
				Max(B.Percentage)
		FROM	DataOutESO DO
				INNER JOIN Persons66 P								ON	P.[mapJobsID] 		= 	DO.[mapJobsID]
																	AND	P.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN Dependents66	AS D						ON 	D.[mapJobsID]		= 	P.[mapJobsID]
																	AND	D.[PersonsID]		= 	P.[PersonsID]	

				INNER JOIN PersoncoverageCampus 					AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
																	AND	PC.[PersonsID]				=	DO.[PersonsID]
				INNER JOIN camProducts 								AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
																	AND	PROD.[ProductsID]			=	PC.[ProductsID]
																	AND	PROD.[EmployerKey]			= 	'8'
				INNER JOIN camOptions								AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
																	AND	OPT.[ProductsID]			=	PC.[ProductsID]
																	AND	OPT.[OptionsID]				=	PC.[OptionsID]
																	AND	OPT.[OptOutFlag]			=	0

				INNER JOIN BeneficiaryCoveragePercents50	AS B	ON 	B.[mapJobsID]		= 	P.[mapJobsID]
																	AND	B.[PersonsID]		= 	P.[PersonsID]
																	AND	B.[DependentsID]	= 	D.[DependentsID]
																	AND B.[ProductsID]		=	PC.[ProductsID]
																	AND	B.[IsPrimary] 		= 	0		--0 Primary beneficiary
				INNER JOIN camEmployerDependentRelation  DR			ON	DR.[EmployersID]	= 	P.[EmployersID]
																	AND	DR.[eeDependentRelationID]	= D.[eeDependentRelationID]
		WHERE 	P.[mapJobsID] = @intJobsID
		GROUP BY
				P.[PersonsID],
				D.[DependentsID],
				RTRIM(ISNULL(D.[LastName], '')) + ' ' + RTRIM(ISNULL(D.[FirstName], '')),
				RTRIM(ISNULL(D.[FirstName], '')) + ' ' + RTRIM(ISNULL(D.[LastName], '')),
				D.[eeDependentRelationID]


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Load #Beneficiary IsPrimary = 0 ', 1, -1, @@ERROR


-- Loop through records and set the Sort Order

set @i = 1

SET @varLogMsg = '#Beneficiary Table updated'

while @i <= 5
	begin
		update 	t
		set 	DepOrder = @i
		from 	#Beneficiary8 t
				join 	(
							select 	t.PersonsID, 
									min(t.[LastFirstName] + cast(t.dependentsid as varchar(10))) as LastFirstNameMin --#3733
							from 	#Beneficiary8 t
							where 	t.DepOrder is null
							group by 
									t.PersonsID
						) as a
					on 	t.PersonsID 	= 	a.PersonsID
					and t.LastFirstName + cast(t.dependentsid as varchar(10)) = 	a.LastFirstNameMin --#3733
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
		[MiscField21] 	= LEFT(t1.FirstLastName, 30),
		[MiscField61] 	= LEFT(t1.Relation, 30),
		[MiscField66]	= t1.Percentage,

		[MiscField22] 	= LEFT(t2.FirstLastName, 30),
		[MiscField62] 	= LEFT(t2.Relation, 30),
		[MiscField67]	= t2.Percentage,

		[MiscField23] 	= LEFT(t3.FirstLastName, 30),
		[MiscField63] 	= LEFT(t3.Relation, 30),
		[MiscField68]	= t3.Percentage,

		[MiscField24] 	= LEFT(t4.FirstLastName, 30),
		[MiscField64] 	= LEFT(t4.Relation, 30),
		[MiscField69]	= t4.Percentage,

		[MiscField25] 	= LEFT(t5.FirstLastName, 30),
		[MiscField65] 	= LEFT(t5.Relation, 30),
		[MiscField70]	= t5.Percentage
FROM	DataOutESO AS DO
		left outer join #Beneficiary8 t1	on 	DO.PersonsID 	= 	t1.PersonsID
										and t1.DepOrder 	= 	1
		left outer join #Beneficiary8 t2	on 	DO.PersonsID 	= 	t2.PersonsID
										and t2.DepOrder 	= 	2
		left outer join #Beneficiary8 t3	on 	DO.PersonsID 	= 	t3.PersonsID
										and t3.DepOrder 	= 	3
		left outer join #Beneficiary8 t4	on 	DO.PersonsID 	= 	t4.PersonsID
										and t4.DepOrder 	= 	4
		left outer join #Beneficiary8 t5	on 	DO.PersonsID 	= 	t5.PersonsID
										and t5.DepOrder 	= 	5
							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


-- clean up 
DROP TABLE #Beneficiary8

/*************************************************************************
		End Beneficiary Mapping Product 8  - IsPrimary = 0
*************************************************************************/

/*************************************************************************
		Begin Beneficiary Mapping Product 13 - IsPrimary = 1
*************************************************************************/

-- Create Temp Table to hold Beneficiary Data
create table #Beneficiary131 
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
INSERT 	INTO #Beneficiary131	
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
				CASE D.[eeDependentRelationID]
					WHEN 23 THEN 'CHILD'
					WHEN 8  THEN 'DOMESTIC PARTNER'
					WHEN 2  THEN 'SPOUSE'
					WHEN 37 THEN 'PARENT'
					ELSE 'OTHER'
				END,
--				DR.[RelationShipName],
				Max(B.Percentage)
		FROM	DataOutESO DO
				INNER JOIN Persons66 P								ON	P.[mapJobsID] 		= 	DO.[mapJobsID]
																	AND	P.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN Dependents66	AS D						ON 	D.[mapJobsID]		= 	P.[mapJobsID]
																	AND	D.[PersonsID]		= 	P.[PersonsID]	

				INNER JOIN PersoncoverageCampus 					AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
																	AND	PC.[PersonsID]				=	DO.[PersonsID]
				INNER JOIN camProducts 								AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
																	AND	PROD.[ProductsID]			=	PC.[ProductsID]
																	AND	PROD.[EmployerKey]			= 	'13'
				INNER JOIN camOptions								AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
																	AND	OPT.[ProductsID]			=	PC.[ProductsID]
																	AND	OPT.[OptionsID]				=	PC.[OptionsID]
																	AND	OPT.[OptOutFlag]			=	0

				INNER JOIN BeneficiaryCoveragePercents50	AS B	ON 	B.[mapJobsID]		= 	P.[mapJobsID]
																	AND	B.[PersonsID]		= 	P.[PersonsID]
																	AND	B.[DependentsID]	= 	D.[DependentsID]
																	AND B.[ProductsID]		=	PC.[ProductsID]
																	AND	B.[IsPrimary] 		= 	1		--0 Primary beneficiary
				INNER JOIN camEmployerDependentRelation  DR			ON	DR.[EmployersID]	= 	P.[EmployersID]
																	AND	DR.[eeDependentRelationID]	= D.[eeDependentRelationID]
		WHERE 	P.[mapJobsID] = @intJobsID
		GROUP BY
				P.[PersonsID],
				D.[DependentsID],
				RTRIM(ISNULL(D.[LastName], '')) + ' ' + RTRIM(ISNULL(D.[FirstName], '')),
				RTRIM(ISNULL(D.[FirstName], '')) + ' ' + RTRIM(ISNULL(D.[LastName], '')),
				D.[eeDependentRelationID]


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Load #Beneficiary IsPrimary = 0 ', 1, -1, @@ERROR


-- Loop through records and set the Sort Order

set @i = 1

SET @varLogMsg = '#Beneficiary Table updated'

while @i <= 5
	begin
		update 	t
		set 	DepOrder = @i
		from 	#Beneficiary131 t
				join 	(
							select 	t.PersonsID, 
									min(t.[LastFirstName] + cast(t.dependentsid as varchar(10))) as LastFirstNameMin --#3733
							from 	#Beneficiary131 t
							where 	t.DepOrder is null
							group by 
									t.PersonsID
						) as a
					on 	t.PersonsID 	= 	a.PersonsID
					and t.LastFirstName + cast(t.dependentsid as varchar(10)) = 	a.LastFirstNameMin --#3733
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
		[MiscField26] 	= LEFT(t1.FirstLastName, 30),
		[MiscField71] 	= LEFT(t1.Relation, 30),
		[MiscField76]	= t1.Percentage,

		[MiscField27] 	= LEFT(t2.FirstLastName, 30),
		[MiscField72] 	= LEFT(t2.Relation, 30),
		[MiscField77]	= t2.Percentage,

		[MiscField28] 	= LEFT(t3.FirstLastName, 30),
		[MiscField73] 	= LEFT(t3.Relation, 30),
		[MiscField78]	= t3.Percentage,

		[MiscField29] 	= LEFT(t4.FirstLastName, 30),
		[MiscField74] 	= LEFT(t4.Relation, 30),
		[MiscField79]	= t4.Percentage,

		[MiscField30] 	= LEFT(t5.FirstLastName, 30),
		[MiscField75] 	= LEFT(t5.Relation, 30),
		[MiscField80]	= t5.Percentage
FROM	DataOutESO AS DO
		left outer join #Beneficiary131 t1	on 	DO.PersonsID 	= 	t1.PersonsID
										and t1.DepOrder 	= 	1
		left outer join #Beneficiary131 t2	on 	DO.PersonsID 	= 	t2.PersonsID
										and t2.DepOrder 	= 	2
		left outer join #Beneficiary131 t3	on 	DO.PersonsID 	= 	t3.PersonsID
										and t3.DepOrder 	= 	3
		left outer join #Beneficiary131 t4	on 	DO.PersonsID 	= 	t4.PersonsID
										and t4.DepOrder 	= 	4
		left outer join #Beneficiary131 t5	on 	DO.PersonsID 	= 	t5.PersonsID
										and t5.DepOrder 	= 	5
							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


-- clean up 
DROP TABLE #Beneficiary131

/*************************************************************************
		End Beneficiary Mapping Product 13  - IsPrimary = 1
*************************************************************************/

/*************************************************************************
		Begin Beneficiary Mapping Product 14  - IsPrimary = 1
*************************************************************************/

-- Create Temp Table to hold Beneficiary Data
create table #Beneficiary141 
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
INSERT 	INTO #Beneficiary141	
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
				CASE D.[eeDependentRelationID]
					WHEN 23 THEN 'CHILD'
					WHEN 8  THEN 'DOMESTIC PARTNER'
					WHEN 2  THEN 'SPOUSE'
					WHEN 37 THEN 'PARENT'
					ELSE 'OTHER'
				END,
--				DR.[RelationShipName],
				Max(B.Percentage)
		FROM	DataOutESO DO
				INNER JOIN Persons66 P								ON	P.[mapJobsID] 		= 	DO.[mapJobsID]
																	AND	P.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN Dependents66	AS D						ON 	D.[mapJobsID]		= 	P.[mapJobsID]
																	AND	D.[PersonsID]		= 	P.[PersonsID]	

				INNER JOIN PersoncoverageCampus 					AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
																	AND	PC.[PersonsID]				=	DO.[PersonsID]
				INNER JOIN camProducts 								AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
																	AND	PROD.[ProductsID]			=	PC.[ProductsID]
																	AND	PROD.[EmployerKey]			= 	'14'
				INNER JOIN camOptions								AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
																	AND	OPT.[ProductsID]			=	PC.[ProductsID]
																	AND	OPT.[OptionsID]				=	PC.[OptionsID]
																	AND	OPT.[OptOutFlag]			=	0

				INNER JOIN BeneficiaryCoveragePercents50	AS B	ON 	B.[mapJobsID]		= 	P.[mapJobsID]
																	AND	B.[PersonsID]		= 	P.[PersonsID]
																	AND	B.[DependentsID]	= 	D.[DependentsID]
																	AND B.[ProductsID]		=	PC.[ProductsID]
																	AND	B.[IsPrimary] 		= 	1		--0 Primary beneficiary
				INNER JOIN camEmployerDependentRelation  DR			ON	DR.[EmployersID]	= 	P.[EmployersID]
																	AND	DR.[eeDependentRelationID]	= D.[eeDependentRelationID]
		WHERE 	P.[mapJobsID] = @intJobsID
		GROUP BY
				P.[PersonsID],
				D.[DependentsID],
				RTRIM(ISNULL(D.[LastName], '')) + ' ' + RTRIM(ISNULL(D.[FirstName], '')),
				RTRIM(ISNULL(D.[FirstName], '')) + ' ' + RTRIM(ISNULL(D.[LastName], '')),
				D.[eeDependentRelationID]


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Load #Beneficiary IsPrimary = 0 ', 1, -1, @@ERROR


-- Loop through records and set the Sort Order

set @i = 1

SET @varLogMsg = '#Beneficiary Table updated'

while @i <= 5
	begin
		update 	t
		set 	DepOrder = @i
		from 	#Beneficiary141 t
				join 	(
							select 	t.PersonsID, 
									min(t.[LastFirstName] + cast(t.dependentsid as varchar(10))) as LastFirstNameMin --#3733
							from 	#Beneficiary141 t
							where 	t.DepOrder is null
							group by 
									t.PersonsID
						) as a
					on 	t.PersonsID 	= 	a.PersonsID
					and t.LastFirstName + cast(t.dependentsid as varchar(10)) = 	a.LastFirstNameMin --#3733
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
		[MiscField31] 	= LEFT(t1.FirstLastName, 30),
		[MiscField81] 	= LEFT(t1.Relation, 30),
		[MiscField86]	= t1.Percentage,

		[MiscField32] 	= LEFT(t2.FirstLastName, 30),
		[MiscField82] 	= LEFT(t2.Relation, 30),
		[MiscField87]	= t2.Percentage,

		[MiscField33] 	= LEFT(t3.FirstLastName, 30),
		[MiscField83] 	= LEFT(t3.Relation, 30),
		[MiscField88]	= t3.Percentage,

		[MiscField34] 	= LEFT(t4.FirstLastName, 30),
		[MiscField84] 	= LEFT(t4.Relation, 30),
		[MiscField89]	= t4.Percentage,

		[MiscField35] 	= LEFT(t5.FirstLastName, 30),
		[MiscField85] 	= LEFT(t5.Relation, 30),
		[MiscField90]	= t5.Percentage
FROM	DataOutESO AS DO
		left outer join #Beneficiary141 t1	on 	DO.PersonsID 	= 	t1.PersonsID
										and t1.DepOrder 	= 	1
		left outer join #Beneficiary141 t2	on 	DO.PersonsID 	= 	t2.PersonsID
										and t2.DepOrder 	= 	2
		left outer join #Beneficiary141 t3	on 	DO.PersonsID 	= 	t3.PersonsID
										and t3.DepOrder 	= 	3
		left outer join #Beneficiary141 t4	on 	DO.PersonsID 	= 	t4.PersonsID
										and t4.DepOrder 	= 	4
		left outer join #Beneficiary141 t5	on 	DO.PersonsID 	= 	t5.PersonsID
										and t5.DepOrder 	= 	5
							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


-- clean up 
DROP TABLE #Beneficiary141

/*************************************************************************
		End Beneficiary Mapping Product 14  - IsPrimary = 1
*************************************************************************/


/*************************************************************************
		Begin Beneficiary Mapping Product 8  - IsPrimary = 1
*************************************************************************/

-- Create Temp Table to hold Beneficiary Data
create table #Beneficiary81 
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
INSERT 	INTO #Beneficiary81	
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
				CASE D.[eeDependentRelationID]
					WHEN 23 THEN 'CHILD'
					WHEN 8  THEN 'DOMESTIC PARTNER'
					WHEN 2  THEN 'SPOUSE'
					WHEN 37 THEN 'PARENT'
					ELSE 'OTHER'
				END,
--				DR.[RelationShipName],
				Max(B.Percentage)
		FROM	DataOutESO DO
				INNER JOIN Persons66 P								ON	P.[mapJobsID] 		= 	DO.[mapJobsID]
																	AND	P.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN Dependents66	AS D						ON 	D.[mapJobsID]		= 	P.[mapJobsID]
																	AND	D.[PersonsID]		= 	P.[PersonsID]	

				INNER JOIN PersoncoverageCampus 					AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
																	AND	PC.[PersonsID]				=	DO.[PersonsID]
				INNER JOIN camProducts 								AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
																	AND	PROD.[ProductsID]			=	PC.[ProductsID]
																	AND	PROD.[EmployerKey]			= 	'8'
				INNER JOIN camOptions								AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
																	AND	OPT.[ProductsID]			=	PC.[ProductsID]
																	AND	OPT.[OptionsID]				=	PC.[OptionsID]
																	AND	OPT.[OptOutFlag]			=	0

				INNER JOIN BeneficiaryCoveragePercents50	AS B	ON 	B.[mapJobsID]		= 	P.[mapJobsID]
																	AND	B.[PersonsID]		= 	P.[PersonsID]
																	AND	B.[DependentsID]	= 	D.[DependentsID]
																	AND B.[ProductsID]		=	PC.[ProductsID]
																	AND	B.[IsPrimary] 		= 	1		--0 Primary beneficiary
				INNER JOIN camEmployerDependentRelation  DR			ON	DR.[EmployersID]	= 	P.[EmployersID]
																	AND	DR.[eeDependentRelationID]	= D.[eeDependentRelationID]
		WHERE 	P.[mapJobsID] = @intJobsID
		GROUP BY
				P.[PersonsID],
				D.[DependentsID],
				RTRIM(ISNULL(D.[LastName], '')) + ' ' + RTRIM(ISNULL(D.[FirstName], '')),
				RTRIM(ISNULL(D.[FirstName], '')) + ' ' + RTRIM(ISNULL(D.[LastName], '')),
				D.[eeDependentRelationID]


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Load #Beneficiary IsPrimary = 0 ', 1, -1, @@ERROR


-- Loop through records and set the Sort Order

set @i = 1

SET @varLogMsg = '#Beneficiary Table updated'

while @i <= 5
	begin
		update 	t
		set 	DepOrder = @i
		from 	#Beneficiary81 t
				join 	(
							select 	t.PersonsID, 
									min(t.[LastFirstName] + cast(t.dependentsid as varchar(10))) as LastFirstNameMin --#3733
							from 	#Beneficiary81 t
							where 	t.DepOrder is null
							group by 
									t.PersonsID
						) as a
					on 	t.PersonsID 	= 	a.PersonsID
					and t.LastFirstName + cast(t.dependentsid as varchar(10)) = 	a.LastFirstNameMin --#3733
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
		[MiscField36] 	= LEFT(t1.FirstLastName, 30),
		[MiscField91] 	= LEFT(t1.Relation, 30),
		[MiscField96]	= t1.Percentage,

		[MiscField37] 	= LEFT(t2.FirstLastName, 30),
		[MiscField92] 	= LEFT(t2.Relation, 30),
		[MiscField97]	= t2.Percentage,

		[MiscField38] 	= LEFT(t3.FirstLastName, 30),
		[MiscField93] 	= LEFT(t3.Relation, 30),
		[MiscField98]	= t3.Percentage,

		[MiscField39] 	= LEFT(t4.FirstLastName, 30),
		[MiscField94] 	= LEFT(t4.Relation, 30),
		[MiscField99]	= t4.Percentage,

		[MiscField40] 	= LEFT(t5.FirstLastName, 30),
		[MiscField95] 	= LEFT(t5.Relation, 30),
		[MiscField100]	= t5.Percentage
FROM	DataOutESO AS DO
		left outer join #Beneficiary81 t1	on 	DO.PersonsID 	= 	t1.PersonsID
										and t1.DepOrder 	= 	1
		left outer join #Beneficiary81 t2	on 	DO.PersonsID 	= 	t2.PersonsID
										and t2.DepOrder 	= 	2
		left outer join #Beneficiary81 t3	on 	DO.PersonsID 	= 	t3.PersonsID
										and t3.DepOrder 	= 	3
		left outer join #Beneficiary81 t4	on 	DO.PersonsID 	= 	t4.PersonsID
										and t4.DepOrder 	= 	4
		left outer join #Beneficiary81 t5	on 	DO.PersonsID 	= 	t5.PersonsID
										and t5.DepOrder 	= 	5
							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


-- clean up 
DROP TABLE #Beneficiary81

/*************************************************************************
		End Beneficiary Mapping Product 8  - IsPrimary = 1
*************************************************************************/



/*************************************************************************
CONVERSION
*************************************************************************/
--SET @varLogMsg = 'Conversions'
--
--EXEC sp_Conversion_ForJobTables	@intEmployersID, 
--								@intJobsID
--
--							
--IF @@ERROR != 0 
--	BEGIN
--		SET		@intError = 10
--		GOTO 	ERRORHANDLER
--	END
--
--EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
BUSINESS RULE
*************************************************************************/
SET @varLogMsg = 'Business Rules'

EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutESO', 'EmployeeBasicLIFECoverage'	
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutESO', 'EmployeeVolADDCurrentElection'	
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutESO', 'EmployeeVolLIFECurrentElection'	
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutESO', 'SpouseVolLIFECurrentElection'	
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutESO', 'ChildVolLIFECurrentElection'
/*
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutESO', 'MiscField49'	
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutESO', 'MiscField52'		


EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutESO', 'MiscField31',		10,	1
--EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutESO', 'MiscField32',		10,	1
EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutESO', 'MiscField35',		10,	1	
EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutESO', 'MiscField39',	10,	1
EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutESO', 'MiscField43',	10,	1	
--EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutESO', 'MiscField44',	10,	1
EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutESO', 'MiscField47',	10,	1	
EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutESO', 'MiscField48',		10,	1	
EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutESO', 'MiscField51',		10,	1	
EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutESO', 'MiscField54',		10,	1	


EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutESO', 'MiscField21'	
EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutESO', 'MiscField22'	
EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutESO', 'MiscField23'	
EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutESO', 'MiscField24'	
EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutESO', 'MiscField25'	
EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutESO', 'MiscField26'	
EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutESO', 'MiscField27'	
*/
/*************************************************************************
		dbo.Persons.Zip, if no extensions default to -0000 after zip code. i.e. 37402-0000
*************************************************************************/
/*
UPDATE	DO
SET		[ZipCode] = DO.[ZipCode] + '-0000'
FROM	DataOutESO AS DO
WHERE	[mapJobsID] = @intJobsID
AND		LEN(LTRIM(RTRIM(DO.[ZipCode]))) = 5


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
*/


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
