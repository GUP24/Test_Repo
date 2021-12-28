CREATE PROCEDURE [Stage].[sp_JobLogic_USANA_C07_FSA_BlueBank]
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
			from USANA to Regence Blue Bank (FSA)

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		11/16/2007	TD #2633 (BAEDI) and ITG #67960

			Gopala					01/10/2007	TD #2795 
									Added logic to update GroupPolicyNumber based on Medical (product 1)
									
			Gopala					03/26/2008	TD #2920
									Added logic to send terms once.
									Added logic to update ProductTerminationDate

			Gopala					05/12/2008	TD #2986
									Corrected logic to send terms once.
									Added logic to update ProductTerminationDate
									
			Richard W Collins		05/23/2008	TD #3012 (BAEDI) and ITG #80144
									Fixed Term add back logic on dependent records to 
									correct demographic for proper dependent (tightened join)
									
			Anthony Bowman			07/09/2008  TD #3059 (BAEDI) and ITG #86536
									Corrected default value for DC indicator field for Adding Back Terms.

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 64
SET		@intJobsID 			= 1136
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_USANA_C07_FSA_BlueBank]	@intEmployersID, 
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

	SET 	@intEmployersID		= 64
	SET		@intJobsID 			= 1136
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_USANA_C07_FSA_BlueBank'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'Dynamic Mapping'

EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1
							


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
		Set EmployerTaxIDNumber to FEDID
*************************************************************************/
SET @varLogMsg = 'Set EmployerTaxIDNumber to FEDID'


UPDATE	DO
SET		[EmployerTaxIDNumber] = E.[FEDID]
FROM	DataOutUSANAC07FSABlueBankDetail DO
		INNER JOIN camEmployers E
			ON E.[EmployerKey] = CAST(DO.[mapEmployersID] as varchar)
WHERE	DO.[mapJobsID] = @intJobsID
 	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/*************************************************************************
		Set GroupPolicyNumber  TD #2795 
*************************************************************************/
SET @varLogMsg = 'Set GroupPolicyNumber'

UPDATE	DO
SET		[GroupPolicyNumber] = 
		CASE 
			WHEN OPT.[EmployerKey] = '1' THEN '45300'
			WHEN OPT.[EmployerKey] IN ('2','3') THEN '99084'
			WHEN OPT.[EmployerKey] = '4' AND PC.[eeCoverageLevelsID] > 1 THEN '49559'
			WHEN OPT.[EmployerKey] = '4' AND PC.[eeCoverageLevelsID] = 1 THEN '49558'
			ELSE '99999'
		END
FROM 	DataOutUSANAC07FSABlueBankDetail DO
		INNER JOIN	Persons50 AS P
			ON 		P.[mapJobsID] 		= 	DO.[mapJobsID]
			AND 	P.[PersonsID] 		=	DO.[PersonsID]
		INNER JOIN 	PersonCoverage50 AS PC	
			ON 		PC.[mapJobsID] 		= 	P.[mapJobsID]
			AND		PC.[EmployersID] 	= 	P.[EmployersID]
			AND		PC.[PersonsID] 		= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON 		PROD.[EmployersID] 	= 	PC.[EmployersID]
			AND		PROD.[ProductsID] 	= 	PC.[ProductsID]
			AND		PROD.[EmployerKey] = '1'	
		INNER JOIN camOptions AS OPT
			ON 		OPT.[EmployersID] 	= 	PC.[EmployersID]
			AND		OPT.[ProductsID]	= 	PC.[ProductsID]
			AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]
WHERE		P.[mapJobsID] = @intJobsID 

-- Default to 99999 if no GroupPolicyNumber is present
UPDATE	DO
SET		[GroupPolicyNumber] = '99999'
FROM 	DataOutUSANAC07FSABlueBankDetail DO
WHERE	DO.[mapJobsID] = @intJobsID 
AND		DO.[GroupPolicyNumber] IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/*************************************************************************
		Set EmployeeCoverageEffectiveDate
*************************************************************************/

CREATE TABLE #tEC
(
	PersonsID int,
	CoverageBeginDate datetime
)

INSERT INTO #tEC (PersonsID, CoverageBeginDate)
SELECT DO.PersonsID, Max(PC.[CoverageBeginDate])
FROM 	DataOutUSANAC07FSABlueBankDetail DO
		INNER JOIN	Persons50 AS P
			ON 		P.[mapJobsID] 		= 	DO.[mapJobsID]
			AND 	P.[PersonsID] 		=	DO.[PersonsID]
		INNER JOIN 	PersonCoverage50 AS PC	
			ON 		PC.[mapJobsID] 		= 	P.[mapJobsID]
			AND		PC.[EmployersID] 	= 	P.[EmployersID]
			AND		PC.[PersonsID] 		= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON 		PROD.[EmployersID] 	= 	PC.[EmployersID]
			AND		PROD.[ProductsID] 	= 	PC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON 		OPT.[EmployersID] 	= 	PC.[EmployersID]
			AND		OPT.[ProductsID]	= 	PC.[ProductsID]
			AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]
WHERE		P.[mapJobsID] = @intJobsID 
AND			PROD.[EmployerKey] IN ('19','20','21')	
AND			DO.[ProcessOrder] = 1
AND			OPT.[OptOutFlag] = 0
GROUP BY
			DO.PersonsID

			
SET @varLogMsg = 'Set EmployeeCoverageEffectiveDate'

UPDATE	DO
SET		[EmployeeCoverageEffectiveDate] = t.CoverageBeginDate
FROM 	DataOutUSANAC07FSABlueBankDetail DO
		INNER JOIN	#tEC AS t
			ON	 	t.[PersonsID] 		=	DO.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID 
AND		DO.[ProcessOrder] = 1
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


DROP TABLE #tEC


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
	Update numeric Relationships to OTHER
*************************************************************************/
SET @varLogMsg = 'Update numeric Relationships to OTHER'

UPDATE	DO
SET		Relationship = 'OTHER'
FROM	DataOutUSANAC07FSABlueBankDetail DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		ISNUMERIC(DO.[Relationship]) = 1
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
/*************************************************************************
BUSINESS RULE
*************************************************************************/

SET @varLogMsg = 'Business Rules'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutUSANAC07FSABlueBankDetail', 'DOB', 101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutUSANAC07FSABlueBankDetail', 'EmployeeCoverageEffectiveDate', 101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutUSANAC07FSABlueBankDetail', 'EmployeeCoverageTerminationDate', 101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutUSANAC07FSABlueBankDetail', 'EmployeeAnnualElectionAmountEffectiveDate', 101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutUSANAC07FSABlueBankDetail', 'ProductCoverageDate', 101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutUSANAC07FSABlueBankDetail', 'ProductTerminationDate', 101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutUSANAC07FSABlueBankDetail', 'EmployeeCoverageEffectiveDate', 101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutUSANAC07FSABlueBankDetail', 'EmployeeCoverageTerminationDate', 101, 	0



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
											@vcAdditionalClause	= 
												'
												AND ISNULL(A.[ProductBAFFCode],'''') = ISNULL(B.[ProductBAFFCode],'''')
												AND ISNULL(A.[RecordType],'''') = ISNULL(B.[RecordType],'''')
												',
											@intAddBackTerm		= 1,
											@intAddBackChange	= 0



											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

									
		/**********************************************************************************************	
				Update Demographic Information from Campus for Records added back
				from the Archive data table.
		**********************************************************************************************/
		SET @varLogMsg = 'Update EE Demographic Information from Campus for Records added back as terms'
		
		UPDATE	DO
		SET		[LastName] 			= 	ISNULL(P.[LastName],' '),
				[FirstName] 		= 	ISNULL(P.[FirstName],' '),
				[MiddleInitial] 	= 	ISNULL(LEFT(P.[MiddleName],1),' '),
				[Address1]			= 	ISNULL(P.[Address],' '),
				[Address2]			= 	ISNULL(P.[Address2],' '),
				[City]				= 	ISNULL(P.[City],' '),
				[State]				= 	ISNULL(P.[State],' '),
				[ZipCode]			= 	ISNULL(P.[Zip],' '),
				[HomePhoneNumber] 	=	ISNULL(REPLACE(P.[HomePhone],'-',''),' '),
				[DOB]				=	ISNULL(P.[DateOfBirth],' ')
		FROM	DataOutUSANAC07FSABlueBankDetail DO
				INNER JOIN Persons50 P
					ON 	P.[mapJobsID] = DO.[mapJobsID]
					AND P.[PersonsID] = DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND		DO.[ProcessOrder] = 1
	 		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		
		/**********************************************************************************************	
				Update Demographic Information from Campus for Records added back
				from the Archive data table - Dependent Record
		**********************************************************************************************/
		SET @varLogMsg = 'Update Dep Demographic Information from Campus for Records added back as terms'		
		UPDATE	DO
		SET		[LastName] 			= 	ISNULL(D.[LastName],' '),
				[FirstName] 		= 	ISNULL(D.[FirstName],' '),
				[MiddleInitial] 	= 	ISNULL(LEFT(D.[MiddleName],1),' '),
				[Address1]			= 	ISNULL(P.[Address],' '),
				[Address2]			= 	ISNULL(P.[Address2],' '),
				[City]				= 	ISNULL(P.[City],' '),
				[State]				= 	ISNULL(P.[State],' '),
				[ZipCode]			= 	ISNULL(P.[Zip],' '),
				[HomePhoneNumber] 	=	ISNULL(REPLACE(P.[HomePhone],'-',''),' '),
				[DOB]				=	ISNULL(D.[DateOfBirth],' ')
		FROM	DataOutUSANAC07FSABlueBankDetail DO
				INNER JOIN Persons50 P
					ON 	P.[mapJobsID] = DO.[mapJobsID]
					AND P.[PersonsID] = DO.[PersonsID]
				INNER JOIN Dependents50 D
					ON 	D.[mapJobsID] = P.[mapJobsID]
					AND D.[PersonsID] = P.[PersonsID]
					-- TD #3012 (Added to force match on proper dependent record)
					AND CAST(D.[DependentsID] as varchar) = DO.HPMemberIDForInsured
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		AND		DO.[ProcessOrder] = 2
	 		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		
		/**********************************************************************************************	
				Update Process Type for EE & Dep
		**********************************************************************************************/
		SET @varLogMsg = 'Update Process Type for EE & Dep'
		
		UPDATE	DO
		SET		[ProcessType] = CASE WHEN ISNULL([ActionFlag],'') = 'N' THEN 'NEW' ELSE 'UPDATE' END
		FROM 	DataOutUSANAC07FSABlueBankDetail DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ProcessOrder] in (1,2)
	 		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			
		
		
		/**********************************************************************************************	
				Update Process Type for Product
		**********************************************************************************************/
		SET @varLogMsg = 'Update Process Type for Product'
		
		UPDATE	DO
		SET		[ProcessType] = CASE WHEN ISNULL([ActionFlag],'') = 'N' THEN 'ADD PRODUCT' ELSE 'UPDATE PRODUCT' END
		FROM 	DataOutUSANAC07FSABlueBankDetail DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ProcessOrder] = 3
	 		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			
		

		/*************************************************************************
				Set EmployeeCoverageTerminationDate (for EM and DE) - TD #2986
		*************************************************************************/

		SET @varLogMsg = 'Set EmployeeCoverageTerminationDate'

		UPDATE	DO
		SET		[EmployeeCoverageTerminationDate] = PC.[CoverageEndDate]
		FROM 	DataOutUSANAC07FSABlueBankDetail DO
				INNER JOIN	Persons50 AS P
					ON 		P.[mapJobsID] 		= 	DO.[mapJobsID]
					AND 	P.[PersonsID] 		=	DO.[PersonsID]
				INNER JOIN 	PersonCoverage50 AS PC	
					ON 		PC.[mapJobsID] 		= 	P.[mapJobsID]
					AND		PC.[EmployersID] 	= 	P.[EmployersID]
					AND		PC.[PersonsID] 		= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD
					ON 		PROD.[EmployersID] 	= 	PC.[EmployersID]
					AND		PROD.[ProductsID] 	= 	PC.[ProductsID]
				INNER JOIN camOptions AS OPT
					ON 		OPT.[EmployersID] 	= 	PC.[EmployersID]
					AND		OPT.[ProductsID]	= 	PC.[ProductsID]
					AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]
		WHERE		DO.[mapJobsID] = @intJobsID 
		AND			DO.[ActionFlag] = 'T'
-- TD #2986 (apply dates to all 3 processOrder steps)
		AND			DO.[ProcessOrder] IN (1,2)
		AND			PROD.[EmployerKey] IN ('19','20','21')		
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
		SET @varLogMsg = 'Track Changes Logic'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
		

		/*************************************************************************
				Set EmployeeCoverageEffectiveDate - for PROD - TD #2986
		*************************************************************************/

		SET @varLogMsg = 'Set EmployeeCoverageEffectiveDate'

		UPDATE	DO
		SET		[ProductTerminationDate] = PC.[CoverageEndDate]
		FROM 	DataOutUSANAC07FSABlueBankDetail DO
				INNER JOIN	Persons50 AS P
					ON 		P.[mapJobsID] 		= 	DO.[mapJobsID]
					AND 	P.[PersonsID] 		=	DO.[PersonsID]
				INNER JOIN 	PersonCoverage50 AS PC	
					ON 		PC.[mapJobsID] 		= 	P.[mapJobsID]
					AND		PC.[EmployersID] 	= 	P.[EmployersID]
					AND		PC.[PersonsID] 		= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD
					ON 		PROD.[EmployersID] 	= 	PC.[EmployersID]
					AND		PROD.[ProductsID] 	= 	PC.[ProductsID]
				INNER JOIN camOptions AS OPT
					ON 		OPT.[EmployersID] 	= 	PC.[EmployersID]
					AND		OPT.[ProductsID]	= 	PC.[ProductsID]
					AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]
		WHERE		DO.[mapJobsID] = @intJobsID 
		AND			DO.[ActionFlag] = 'T'
-- TD #2986 (apply dates to all 3 processOrder steps)
		AND			DO.[ProcessOrder] = 3
		AND			PROD.[EmployerKey] IN ('19','20','21')		
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
		SET @varLogMsg = 'Track Changes Logic'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

		/**********************************************************************************************	
				Do not send term more than once TD #2920
		**********************************************************************************************/
/*
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutUSANAC07FSABlueBankDetail',
									@vcColumnName	= 'EmployeeCoverageTerminationDate',
									@intTimeOrDays	= 1
*/

	END
	

/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutUSANAC07FSABlueBankDetail', 'DOB', 101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutUSANAC07FSABlueBankDetail', 'EmployeeCoverageEffectiveDate', 101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutUSANAC07FSABlueBankDetail', 'EmployeeCoverageTerminationDate', 101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutUSANAC07FSABlueBankDetail', 'EmployeeAnnualElectionAmountEffectiveDate', 101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutUSANAC07FSABlueBankDetail', 'ProductCoverageDate', 101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutUSANAC07FSABlueBankDetail', 'ProductTerminationDate', 101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutUSANAC07FSABlueBankDetail', 'EmployeeCoverageEffectiveDate', 101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutUSANAC07FSABlueBankDetail', 'EmployeeCoverageTerminationDate', 101, 	0


SET @varLogMsg = 'Term add-back Formatting'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'

/*************************************************************************
		Send terms once - for PROD - TD #2986
*************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 98
FROM	DataOutUSANAC07FSABlueBankDetail AS DO
		INNER JOIN ArchiveDataOutUSANAC07FSABlueBankDetail AS ADO
			ON 	ADO.[mapJobsID] 	= 	DO.[mapJobsID]
			AND	ADO.[mapperid] 		= 	DO.[mapperid]
			AND	ISNULL(ADO.[ProductBAFFCode], '') 		= 	ISNULL(DO.[ProductBAFFCode], '')
			AND	ISNULL(ADO.[EmployeeCoverageTerminationDate], '') 	= 	ISNULL(DO.[EmployeeCoverageTerminationDate], '')
			AND ADO.[ProcessOrder] = DO.[ProcessOrder]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[EmployeeCoverageTerminationDate] IS NOT NULL
AND		DO.[ProcessOrder] = 1


-- Error out all rows for the person (if term'd)
UPDATE	DO
SET		[ErrorFlag] = DO1.[ErrorFlag]
FROM 	DataOutUSANAC07FSABlueBankDetail DO
		INNER JOIN	DataOutUSANAC07FSABlueBankDetail AS DO1
			ON 		DO1.[mapJobsID] 		= 	DO.[mapJobsID]
			AND 	DO1.[PersonsID] 		=	DO.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO1.[ErrorFlag] IS NOT NULL

/***************************************************************************************
		Corrected default value for DC indicator field for Adding Back Terms.  TD #3059*
****************************************************************************************/

UPDATE	DO
SET		[DebitCardIdentifier] = 'N'
FROM	DataOutUSANAC07FSABlueBankDetail AS DO
Where	DO.[mapJobsID] = @intJobsID AND DO.[DebitCardIdentifier] = 'Y'

/*************************************************************************
	 HEADER / TRAILER
*************************************************************************/

SET @varLogMsg = 'HEADER'	

DELETE
FROM	DataOutUSANAC07FSABlueBankHeader
WHERE	[mapJobsID] = @intJobsID

INSERT INTO DataOutUSANAC07FSABlueBankHeader
(
	mapEmployersID,
	mapJobsID,
	mapFileLoadLogID,
	RecordType,
	BHBHPIdentifier,
	BHBHPName,
	VendorName,
	FileCreationDate,
	NumberOfDetailRecords,
	ProcessOrder,
	IncludeInFile,
	ArchiveData,
	ErrorFlag,
	ActionFlag

)
SELECT
	@intEmployersID,
	@intJobsID,
	@intLogLoadID,
	'FH',
	'350100000',
	CONVERT(varchar,getdate(),112) + LEFT(REPLACE(CONVERT(varchar,getdate(),114),':',''),4) + 'UT',
	' ',
	CONVERT(varchar,getdate(),101),		-- FileCreationDate
	' ',								-- Number of Detail Records
	1,
	1,
	0,
	NULL,
	NULL
	

IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg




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