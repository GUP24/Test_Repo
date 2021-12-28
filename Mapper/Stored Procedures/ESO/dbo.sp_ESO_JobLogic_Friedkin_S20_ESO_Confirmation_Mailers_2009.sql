CREATE PROCEDURE stage.sp_ESO_JobLogic_Friedkin_S20_ESO_Confirmation_Mailers_2009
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

Authors	:	Anthony Bowman			11/04/2008

			Gopala					01/20/2010	QC #3733
									Modified beneficiary logic to account for multiple dependents with the exact
									same name.

History:	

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


EXEC 	[dbo].[sp_JobLogic_Friedkin_S20_ESO_Confirmation_Mailers_2009]	@intEmployersID, 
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

	SET 	@intEmployersID		= 80
	SET		@intJobsID 			= 944
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_ESO_JobLogic_Friedkin_S20_ESO_Confirmation_Mailers_2009'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
--SET @varLogMsg = 'Dynamic Mapping'
--
--EXEC sp_br_DynamicMapping	@intEmployersID, 
--							@intJobsID, 
--							@intLogLoadID, 
--							1
--							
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
		Additional Mapping (if any)
*************************************************************************/

/*************************************************************************
	Update for Product 8
*************************************************************************/

UPDATE	DO
SET		[MiscField32] 	= 	OPT.[OptionName],
		[MiscField34]						=	
			CASE
				WHEN PC.[TaxFlag] = 0 THEN 'post tax'
				ELSE 'pretax'
			END,
		[MiscField35]						=	
			CASE
				WHEN PC.[TaxFlag] = 0 THEN PC.[PayPeriodCostPost]
				ELSE PC.[PayPeriodCostPre]
			END
FROM	DataOutESO AS DO
		INNER JOIN PersoncoverageCampus AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	= 	'8'
		INNER JOIN camOptions		AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
											AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID] 	= 	@intJobsID


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Product 8', 1, -1, @@ERROR

/*************************************************************************
	Update for Product 9
*************************************************************************/

UPDATE	DO
SET		[MiscField49]						=	PC.[Volume],
		[MiscField50]						=	
			CASE
				WHEN PC.[TaxFlag] = 0 THEN 'post tax'
				ELSE 'pretax'
			END,
		[MiscField51]						=	
			CASE
				WHEN PC.[TaxFlag] = 0 THEN PC.[PayPeriodCostPost]
				ELSE PC.[PayPeriodCostPre]
			END
FROM	DataOutESO AS DO
		INNER JOIN PersoncoverageCampus AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	= 	'9'
		INNER JOIN camOptions		AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
											AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID] 	= 	@intJobsID


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Product 9', 1, -1, @@ERROR

/*************************************************************************
	Update for Product 12
*************************************************************************/

UPDATE	DO
SET		[MiscField52]						=	PC.[Volume],
		[MiscField53]						=	
			CASE
				WHEN PC.[TaxFlag] = 0 THEN 'post tax'
				ELSE 'pretax'
			END,
		[MiscField54]						=	
			CASE
				WHEN PC.[TaxFlag] = 0 THEN PC.[PayPeriodCostPost]
				ELSE PC.[PayPeriodCostPre]
			END
FROM	DataOutESO AS DO
		INNER JOIN PersoncoverageCampus AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	= 	'12'
		INNER JOIN camOptions		AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
											AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID] 	= 	@intJobsID


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Product 12', 1, -1, @@ERROR

/*************************************************************************
	Update for Product 13
*************************************************************************/
UPDATE	DO
SET		[MiscField55] 	= 	OPT.[OptionName],
		[EmployeeBasicLIFECoverage]			=	PC.[Volume],
		[MiscField30]						=	
			CASE
				WHEN PC.[TaxFlag] = 0 THEN 'post tax'
				ELSE 'pretax'
			END,
		[MiscField31]						=	
			CASE
				WHEN PC.[TaxFlag] = 0 THEN PC.[PayPeriodCostPost]
				ELSE PC.[PayPeriodCostPre]
			END
FROM	DataOutESO AS DO
		INNER JOIN PersoncoverageCampus AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	= 	'13'
		INNER JOIN camOptions		AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
											AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID] 	= 	@intJobsID


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Product 13', 1, -1, @@ERROR


/*************************************************************************
	Update for Product 14
*************************************************************************/
UPDATE	DO
SET		[MiscField36]					 	= 	OPT.[OptionName],
		[EmployeeVolLIFECurrentElection]	=	PC.[Volume],
		[MiscField38]						=	
			CASE
				WHEN PC.[TaxFlag] = 0 THEN 'post tax'
				ELSE  'pretax'
			END,
		[MiscField39]						=	
			CASE
				WHEN PC.[TaxFlag] = 0 THEN PC.[PayPeriodCostPost]
				ELSE PC.[PayPeriodCostPre]
			END
FROM	DataOutESO AS DO
		INNER JOIN PersoncoverageCampus AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	= 	'14'
		INNER JOIN camOptions		AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
											AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID] 	= 	@intJobsID


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Product 14', 1, -1, @@ERROR

/*************************************************************************
	Update for Product 15
*************************************************************************/
UPDATE	DO
SET		[MiscField40]					 	= 	OPT.[OptionName],
		[SpouseVolLIFECurrentElection]		=	PC.[Volume],
		[MiscField42]						=	
			CASE
				WHEN PC.[TaxFlag] = 0 THEN 'post tax'
				ELSE 'pretax'
			END,
		[MiscField43]						=	
			CASE
				WHEN PC.[TaxFlag] = 0 THEN PC.[PayPeriodCostPost]
				ELSE PC.[PayPeriodCostPre]
			END
FROM	DataOutESO AS DO
		INNER JOIN PersoncoverageCampus AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	= 	'15'
		INNER JOIN camOptions		AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
											AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID] 	= 	@intJobsID


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Product 16', 1, -1, @@ERROR

/*************************************************************************
	Update for Product 18
*************************************************************************/
UPDATE	DO
SET		[MiscField44]					 	= 	OPT.[OptionName],
		[ChildVolLIFECurrentElection]		=	PC.[Volume],
		[MiscField46]						=	
			CASE
				WHEN PC.[TaxFlag] = 0 THEN 'post tax'
				ELSE 'pretax'
			END,
		[MiscField47]						=	
			CASE
				WHEN PC.[TaxFlag] = 0 THEN PC.[PayPeriodCostPost]
				ELSE PC.[PayPeriodCostPre]
			END
		
		
FROM	DataOutESO AS DO
		INNER JOIN PersoncoverageCampus AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	= 	'18'
		INNER JOIN camOptions		AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
											AND	OPT.[OptOutFlag]	=	0
WHERE	DO.[mapJobsID] 	= 	@intJobsID


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Product 18', 1, -1, @@ERROR


/******************************************************************************
	SUM up all MiscFields Below
******************************************************************************/

UPDATE	DO
SET		[MiscField48] 	= 	(
													CAST(ISNULL(DO.[MiscField31], 0) AS decimal(18, 2)) +
													CAST(ISNULL(DO.[MiscField35], 0) AS decimal(18, 2)) +
													CAST(ISNULL(DO.[MiscField39], 0) AS decimal(18, 2)) +
													CAST(ISNULL(DO.[MiscField43], 0) AS decimal(18, 2)) +
													CAST(ISNULL(DO.[MiscField47], 0) AS decimal(18, 2)) +
													CAST(ISNULL(DO.[MiscField51], 0) AS decimal(18, 2)) +
													CAST(ISNULL(DO.[MiscField54], 0) AS decimal(18, 2)) 
												)
FROM	DataOutESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Total', 1, -1, @@ERROR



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
				RTRIM(ISNULL(D.[LastName], '')) + ' ' + RTRIM(ISNULL(D.[FirstName], '')),
				RTRIM(ISNULL(D.[FirstName], '')) + ' ' + RTRIM(ISNULL(D.[LastName], '')),
				DR.[RelationShipName]


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Load #Beneficiary IsPrimary = 0 ', 1, -1, @@ERROR


-- Loop through records and set the Sort Order
declare @i int

set @i = 1

SET @varLogMsg = '#Beneficiary Table updated'


-- QC #3733 -- concatinated lastfirstname with dependentsid to keep dependents with same first and last name seperate
while @i <= 7
	begin
		update 	t
		set 	DepOrder = @i
		from 	#Beneficiary t
				join 	(
							select 	t.PersonsID, 
									min(t.[LastFirstName] + cast(t.dependentsid as varchar(10))) as LastFirstNameMin
							from 	#Beneficiary t
							where 	t.DepOrder is null
							group by 
									t.PersonsID
						) as a
					on 	t.PersonsID 	= 	a.PersonsID
					and t.LastFirstName + cast(t.dependentsid as varchar(10)) = 	a.LastFirstNameMin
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
		[MiscField1] 	= LEFT(t1.FirstLastName, 30),
		[MiscField11] 	= LEFT(t1.Relation, 30),
		[MiscField21]	= t1.Percentage,

		[MiscField2] 	= LEFT(t2.FirstLastName, 30),
		[MiscField12] 	= LEFT(t2.Relation, 30),
		[MiscField22]	= t2.Percentage,

		[MiscField3] 	= LEFT(t3.FirstLastName, 30),
		[MiscField13] 	= LEFT(t3.Relation, 30),
		[MiscField23]	= t3.Percentage,

		[MiscField4] 	= LEFT(t4.FirstLastName, 30),
		[MiscField14] 	= LEFT(t4.Relation, 30),
		[MiscField24]	= t4.Percentage,

		[MiscField5] 	= LEFT(t5.FirstLastName, 30),
		[MiscField15] 	= LEFT(t5.Relation, 30),
		[MiscField25]	= t5.Percentage,

		[MiscField6] 	= LEFT(t6.FirstLastName, 30),
		[MiscField16] 	= LEFT(t6.Relation, 30),
		[MiscField26]	= t6.Percentage,

		[MiscField7] 	= LEFT(t7.FirstLastName, 30),
		[MiscField17] 	= LEFT(t7.Relation, 30),
		[MiscField27]	= t7.Percentage
FROM	DataOutESO AS DO
		left outer join #Beneficiary t1	on 	DO.PersonsID 	= 	t1.PersonsID
										and t1.DepOrder 	= 	1
		left outer join #Beneficiary t2	on 	DO.PersonsID 	= 	t2.PersonsID
										and t2.DepOrder 	= 	2
		left outer join #Beneficiary t3	on 	DO.PersonsID 	= 	t3.PersonsID
										and t3.DepOrder 	= 	3
		left outer join #Beneficiary t4	on 	DO.PersonsID 	= 	t4.PersonsID
										and t4.DepOrder 	= 	4
		left outer join #Beneficiary t5	on 	DO.PersonsID 	= 	t5.PersonsID
										and t5.DepOrder 	= 	5
		left outer join #Beneficiary t6	on 	DO.PersonsID 	= 	t6.PersonsID
										and t6.DepOrder 	= 	6
		left outer join #Beneficiary t7	on 	DO.PersonsID 	= 	t7.PersonsID
										and t7.DepOrder 	= 	7

							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


-- clean up 
DROP TABLE #Beneficiary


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

/*************************************************************************
		dbo.Persons.Zip, if no extensions default to -0000 after zip code. i.e. 37402-0000
*************************************************************************/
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


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
--IF @intTrackChanges = 1 
--	BEGIN
--		/*********************************************
--				Flag the New Records with a N
--		*********************************************/
--		SET @varLogMsg = 'sp_Change_Mark_New_Records'
--		
--		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
--											@intJobsID, 
--											@vcAdditionalClause	= '',
--											@intAddBackTerm		= 0,
--											@intAddBackChange	= 0
--
--											
--		IF @@ERROR != 0 
--			BEGIN
--				SET @intError = 10
--				GOTO ERRORHANDLER
--			END
--
--		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
--		

		/**********************************************************************************************	
				Set Coverage End Date for termed records
		**********************************************************************************************/
		/*
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutActivisionC09ADPFSAED',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'HealthCareIneligibleDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '19',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 999
		*/
		

		/**********************************************************************************************	
				Update Demographic Information from Campus for Records added back
				from the Archive data table.
		**********************************************************************************************/
		/*
		UPDATE	DO
		SET		[LastName] = P.[LastName],
				[FirstName] = P.[FirstName]
				.
				.
				.
		FROM	DataOutXXX DO
				INNER JOIN Persons P
					ON P.[mapJobsID] = DO.[mapJobsID]
					ON P.[PersonsID] = DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		*/
		
		
		/**********************************************************************************************	
				Do not send term
		**********************************************************************************************/
		/*
		SET @varLogMsg = 'Track Changes Logic'
			
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOUTxxx',
									@vcColumnName	= 'Fieldxxx',
									@intTimeOrDays	= 0
		
		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
			END
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
		*/
--	END
	

/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
--EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'DependentCareEligDate',				999, 	0

/*
SET @varLogMsg = 'Term add-back Formatting'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'
*/

/*************************************************************************
	 HEADER / TRAILER
*************************************************************************/
/*
SET @varLogMsg = 'HEADER / TRAILER'	



IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

*/


RETURN


ERRORHANDLER:
	--Get the SP name
	SELECT	@varSPName = object_name(@@procid)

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
