   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_TrackChanges_Belcan_C01_Anthem]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_TrackChanges_Belcan_C01_Anthem]
GO



CREATE PROCEDURE dbo.sp_TrackChanges_Belcan_C01_Anthem
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes between the Anthem Files


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		11/11/2002
			Hung Bui		01/08/2002	Modified
										Added code according to revision 1.7
										Updated the effective date and coverage tiers logic in record layout 
										(field # 10 and # 20)
			Hung Bui		02/25/2003	Modified
										More code changes according to revision 1.11
										Field 7, 10, 20, 23, 47

			Hung Bui		02/26/2003	Created from scratch
			Hung Bui		04/02/2003	Added code for MemberIsAStudent
			Thuy Bui		10/22/2003	Modified
										Added code per Nuchada email

										1)If employee changes from B to A or D to A and the coverage end date of the dependent(s) is present, then add back the term record of the terminated dependent, else do nothing.

										For example:

										Employee currently having D (EE+Child(ren))- he has dependent a and dependent b, then change to A (EE+Family) - he add dependent c and terminate dependent b. In this case, employee changes from D to A, however, we still want to add back the termination record of dependent b.

										2)If employee changes from A to B or A to D, then add back the termination record of the terminated dependent(s)

										3)If emploee is termed, then add back the term record(s) of the whole family.
										

History:	

Notes:		

Sample:

exec 	sp_TrackChanges_Belcan_C01_Anthem 26, 260, 1, -1
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @intBaseTranCount	int

DECLARE @dteCurrentDate			datetime
DECLARE @dteTempDate			datetime

DECLARE	@intRecordID			int
DECLARE	@inteeDependentStatusID	int
DECLARE	@intAge					int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intTestMode		int
	DECLARE	@intFileLoadLogID	int

	SET @intEmployersID 		= 26
	SET @intJobsID 				= 260
	SET	@intTestMode			= 1
	SET	@intFileLoadLogID		= -1
*/

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT


/***********************************************************
		Status, FamilyIndicator, MedicalCoverageLevel, EligibilityDate
		**This field should be consistent for the whole family. 
		This is the coverage level of the active/term subscriber
***********************************************************/
UPDATE	DOM
SET		[Status] 				= DOS.[Status],
		[FamilyIndicator] 		= DOS.[FamilyIndicator],
		[MedicalCoverageLevel] 	= DOS.[MedicalCoverageLevel],
		[EligibilityDate] 		= DOS.[EligibilityDate]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOM
			ON DOM.[PersonsMapperID] = DOS.[PersonsMapperID]
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[ErrorFlag] IS NULL
AND		DOS.[MemberRelationShip] = 'M'							-- Subscriber
AND		(
			DOS.[ActionFlag] IS NULL OR
			DOS.[ActionFlag] NOT LIKE 'T%'
		)
AND		DOM.[ErrorFlag] IS NULL
AND		DOM.[MemberRelationShip] != 'M'							-- Members


/*********************************************
		Flag the New Records with a N
*********************************************/
EXEC sp_Change_Mark_New_Records		@intEmployersID,
									@intJobsID,
									@vcAdditionalClause = '',
									@intAddBackTerm		= 1,
									@intAddBackChange	= 1


/**********************************************************************************************	
--		Set Coverage End Date for termed records, Subscriber
**********************************************************************************************/
DECLARE	@varValue	varchar(255)
SET		@varValue = CAST(GETDATE() as varchar)

EXEC 	sp_TC_StampTermDate			@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutBelcanC01AnthemSubscriber',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'CoverageEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '45',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '1',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101

IF @@ERROR != 0 
	BEGIN
		SET @intError = 9
		GOTO ERRORHANDLER
	END


EXEC 	sp_TC_StampTermDate			@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutBelcanC01AnthemSubscriber',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'EligibilityDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '45',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '1',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101

IF @@ERROR != 0 
	BEGIN
		SET @intError = 10
		GOTO ERRORHANDLER
	END


/**********************************************************************************************	
		Err out records with [ActionFlag] = 'TC' AND [FamilyIndicator] NOT changing from B to D
		or from D to B
**********************************************************************************************/
/*
UPDATE	DO
SET		[ErrorFlag] = 1
FROM	DataOutBelcanC01AnthemSubscriber AS DO
WHERE	DO.[ActionFlag] = 'TC'
AND		DO.[MapperID] IN
(
		SELECT	DO1.[MapperID]
		FROM	DataOutBelcanC01AnthemSubscriber AS DO1
				INNER JOIN DataOutBelcanC01AnthemSubscriber AS DO2
					ON DO2.[MapperID] = DO1.[MapperID]
		WHERE	DO1.[mapJobsID] = @intJobsID
		AND		DO1.[ErrorFlag] IS NULL
		AND		DO1.[ActionFlag] = 'TC'
		AND 	DO1.[FamilyIndicator] IN ('B', 'D')
		AND		DO2.[ErrorFlag] IS NULL
		AND		(
				DO2.[ActionFlag] IS NULL OR
				DO2.[ActionFlag] != 'TC'
				)
		AND 	DO2.[FamilyIndicator] IN ('B', 'D')
)
*/


/**********************************************************************************************	
		Update data for termed changed records
**********************************************************************************************/
UPDATE	DO
SET		[Status] = 'TERM',
		[EligibilityType] =
			CASE
				WHEN [MemberRelationship] = 'M' THEN 'TM'
				ELSE NULL
			END,
		[MemberStatus] = NULL,
		[MemberEligibilityType] = 'TM'
FROM	DataOutBelcanC01AnthemSubscriber AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] = 'TC'


/**********************************************************************************************	
		Update data for termed records
**********************************************************************************************/
UPDATE	DO
SET		[Status] = 'TERM',
		[EligibilityType] =
			CASE
				WHEN [MemberRelationship] = 'M' THEN 'TM'
				ELSE NULL
			END,
		[MemberStatus] = NULL,
		[MemberEligibilityType] = 'TM'
FROM	DataOutBelcanC01AnthemSubscriber AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] = 'T'


/**********************************************************************************************	
		IF subscriber active then coverage change date of the active subscriber.
		If the subscriber termed then coverage end date of the termed subscriber.
		Either case, the EligibilityDate contains that information.
**********************************************************************************************/
UPDATE	DO2
SET		[EligibilityDate] = DO1.[EligibilityDate]
FROM	DataOutBelcanC01AnthemSubscriber AS DO1
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DO2
			ON DO2.[MapperID] = DO1.[MapperID]
WHERE	DO1.[mapJobsID] = @intJobsID
AND		DO1.[ErrorFlag] IS NULL
AND		DO1.[MemberRelationship] = 'M'
AND		DO2.[ErrorFlag] IS NULL
AND		DO2.[MemberRelationship] != 'M'


-- Update MemberCOBIndicator
UPDATE	DO
SET		[MemberCOBIndicator] = 'Y'
FROM	DataOutBelcanC01AnthemSubscriber AS DO
		INNER JOIN PersonCOBCoverage45 AS COB
			ON COB.[PersonsID] = DO.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[DependentsMapperID] IS NULL


/**********************************************************************************************	
		Err the records that do not have a valid member's relationship code
**********************************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 2
FROM	DataOutBelcanC01AnthemSubscriber DO
WHERE	DO.mapJobsID = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		(
		DO.MemberRelationship IS NULL OR 
		DO.MemberRelationship NOT IN ('M', 'H', 'W', 'S', 'D')
		)


/**********************************************************************************************	
		Err the records that have the coverage end date before or equal the coverage begin date
**********************************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 3
FROM	DataOutBelcanC01AnthemSubscriber DO
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ErrorFlag IS NULL
AND		(
		DO.[CoverageBeginDate] IS NOT NULL AND
		DO.[CoverageEndDate] IS NOT NULL AND
		DATEDIFF(d, CAST(DO.[CoverageEndDate] as datetime), CAST(DO.[CoverageBeginDate] as datetime)) >= 0
		)


/**********************************************************************************************	
		Err the records that is term due to coverage end date present but having another
		term record due to coverage level change
**********************************************************************************************/
UPDATE	DO1
SET		[ErrorFlag] = 4
FROM	DataOutBelcanC01AnthemSubscriber DO1
		INNER JOIN DataOutBelcanC01AnthemSubscriber DO2
			ON DO2.[MapperID] = DO1.[MapperID]
WHERE	DO1.[mapJobsID] = @intJobsID
AND		DO1.[ErrorFlag] IS NULL
AND		DO1.[EligibilityType] = 'TM'
AND		(
		DO1.[ActionFlag] IS NULL OR
		DO1.[ActionFlag] != 'TC'
		)
AND		DO2.[ErrorFlag] IS NULL
AND		DO2.[EligibilityType] = 'TM'
AND		DO2.[ActionFlag] = 'TC'


/**********************************************************************************************	
		For the termination records
		However, if the employee changes anthem coverage from B to D or D to B, 
		then set this date for both the employee and dependent to the coverage end date from 
		the termed dependent.
**********************************************************************************************/
UPDATE	DO1
SET		[CoverageEndDate] = DO2.[CoverageEndDate],
		[EligibilityDate] = DO2.[EligibilityDate]
FROM	DataOutBelcanC01AnthemSubscriber DO1
		INNER JOIN DataOutBelcanC01AnthemSubscriber DO2
			ON DO2.[PersonsMapperID] = DO1.[PersonsMapperID]
WHERE	DO1.[mapJobsID] = @intJobsID
AND		DO1.[ErrorFlag] IS NULL
AND		DO1.[ActionFlag] = 'TC'
AND		DO1.[FamilyIndicator] IN ('B', 'D') 
AND		DO2.[Status] = 'TERM'
AND		DO2.[MemberRelationship] != 'M'								-- Dependent


/**********************************************************************************************	
		For the active records
		The coverage effective date = coverage change date for the employee unless the employee 
		had changed anthem coverage from B to D or from D to B.  In this case, the employee’s 
		effective date will be set to the active dependent’s coverage change date.
**********************************************************************************************/
UPDATE	DO1
SET		[EligibilityDate] = DO2.[CoverageChangeDate],
		[MemberEligibilityDate] = DO2.[CoverageChangeDate]
FROM	DataOutBelcanC01AnthemSubscriber DO1
		INNER JOIN DataOutBelcanC01AnthemSubscriber DO2
			ON DO2.[PersonsMapperID] = DO1.[PersonsMapperID]
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber ADO
			ON ADO.[PersonsMapperID] = DO1.[PersonsMapperID]
WHERE	DO1.[mapJobsID] = @intJobsID
AND		DO1.[ErrorFlag] IS NULL
AND		DO1.[ActionFlag] = 'C'
AND		DO1.[FamilyIndicator] IN ('B', 'D') 
AND		DO2.[Status] = 'ACTI'
AND		DO2.[MemberRelationship] != 'M'								-- Dependent
AND		ADO.[FamilyIndicator] IN ('B', 'D') 


/**********************************************************************************************	
		Err the records that have eligibility date older than 70 days
		**can you screen out the coverage end date that is older than 70 days
**********************************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 5
FROM	DataOutBelcanC01AnthemSubscriber DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DATEDIFF(	
					d, 
					CAST(DO.[CoverageEndDate] AS datetime), 
					GetDate()
				) >= 70


exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanC01AnthemSubscriber', 'CoverageEndDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanC01AnthemSubscriber', 'EligibilityDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanC01AnthemSubscriber', 'MemberEligibilityDate',	101


/**********************************************************************************************	
		Error the records that we have already sent as Termd 2 months ago
**********************************************************************************************/
UPDATE 	DO
SET 	[ErrorFlag] = 6
FROM	DataOutBelcanC01AnthemSubscriber DO
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriberHistory ADOH
			ON 	DO.[MapperID] = ADOH.[MapperID]
			AND ISNULL(DO.[EligibilityDate], '') = ISNULL(ADOH.[EligibilityDate], '')
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[Status] = 'TERM'
AND		ADOH.[Status] = 'TERM'
AND		DATEDIFF(	
					d, 
					CAST(DO.[EligibilityDate] AS datetime), 
					GetDate()
				) >= 60


IF @@ERROR != 0 
	BEGIN
		SET @intError = 8
		GOTO ERRORHANDLER
	END
	

/**********************************************************************************************	
		1) If employee changes from B to A or D to A and the coverage end date of the dependent(s) is present, 
		then add back the term record of the terminated dependent, else do nothing.
**********************************************************************************************/
UPDATE 	DOD
SET 	[ErrorFlag] = 7
FROM	DataOutBelcanC01AnthemSubscriber AS DOM
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOD
			ON 	DOD.[PersonsMapperID] = DOM.[PersonsMapperID]
		INNER JOIN PersonCoverage45 AS PC	
			ON 	PC.PersonsID = DOD.PersonsID
		INNER JOIN Dependents45	AS D	
			ON 	D.PersonsID = PC.PersonsID
		INNER JOIN DependentCoverage45 AS DC 
			ON 	DC.DependentsID = D.DependentsID
			AND DC.PersonsCoverageID = PC.PersonsCoverageID
		INNER JOIN camProducts AS PROD 
			ON 	PROD.ProductsID = PC.ProductsID
WHERE 	DOM.[mapJobsID] = @intJobsID
AND		DOM.[ActionFlag] = 'C'
AND		DOM.[MemberRelationship] = 'M'
AND		DOM.[FamilyIndicator] = 'A'
AND		DOD.[ErrorFlag] IS NULL
AND		DOD.[MemberRelationship] != 'M'
AND		DOD.[ActionFlag] = 'TC'
AND		PROD.[EmployerKey] = '1'
AND		DC.[CoverageEndDate] IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 11
		GOTO ERRORHANDLER
	END
	

/**********************************************************************************************	
		Err out non spouse dependent records with [ActionFlag] = 'TC' AND [FamilyIndicator] 
		changing from A or B to D
**********************************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 8
FROM	DataOutBelcanC01AnthemSubscriber AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'TC'
AND		DO.[MemberRelationship] IN ('S', 'D')
AND		DO.[PersonsMapperID] IN
(
		SELECT	DO.[PersonsMapperID]
		FROM	DataOutBelcanC01AnthemSubscriber AS DO
				INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
					ON ADO.[MapperID] = DO.[MapperID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[MemberRelationship] = 'M'
		AND 	DO.[FamilyIndicator] = 'D'
		AND 	ADO.[FamilyIndicator] IN ('A', 'B')
)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 12
		GOTO ERRORHANDLER
	END
	

/**********************************************************************************************	
		Err out spouse dependent records with [ActionFlag] = 'TC' AND [FamilyIndicator] 
		changing from A to B OR from B to A
**********************************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 9
FROM	DataOutBelcanC01AnthemSubscriber AS DO
WHERE	DO.[ActionFlag] = 'TC'
AND		DO.[MemberRelationship] IN ('H', 'W')
AND		DO.[PersonsMapperID] IN
(
		SELECT	DO.[PersonsMapperID]
		FROM	DataOutBelcanC01AnthemSubscriber AS DO
				INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriber AS ADO
					ON ADO.[MapperID] = DO.[MapperID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[MemberRelationship] = 'M'
		AND 	(
					(
						DO.[FamilyIndicator] = 'B' AND 
						ADO.[FamilyIndicator] = 'A'
					) OR
					(
						DO.[FamilyIndicator] = 'A' AND 
						ADO.[FamilyIndicator] = 'B'
					)
				)
)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 13
		GOTO ERRORHANDLER
	END
	

/**********************************************************************************************	
		Err out dependent records with [MemberEligibilityType] = 'TM' AND [CoverageEndDate] 
		IS NULL
**********************************************************************************************/
UPDATE	DOT1
SET		[ErrorFlag] = 10
FROM	DataOutBelcanC01AnthemSubscriber AS DOT1
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOT2
			ON DOT2.[PersonsMapperID] = DOT1.[PersonsMapperID]
WHERE	DOT1.[MemberEligibilityType] = 'TM'
AND		DOT2.[MemberEligibilityType] = 'TM'
AND		DOT1.[ErrorFlag] IS NULL
AND		DOT1.[MemberRelationShip] != 'M'							-- Members
AND		DOT2.[MemberRelationShip] != 'M'							-- Members
AND		DOT1.[CoverageEndDate] IS NULL
AND		DOT2.[CoverageEndDate] IS NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 14
		GOTO ERRORHANDLER
	END
	

/***********************************************************
		Status, FamilyIndicator, MedicalCoverageLevel, EligibilityDate
		**This field should be consistent for the whole family. 
		This is the coverage level of the active/term subscriber
***********************************************************/
UPDATE	DOM
SET		[Status] 				= DOS.[Status],
		[FamilyIndicator] 		= DOS.[FamilyIndicator],
		[MedicalCoverageLevel] 	= DOS.[MedicalCoverageLevel],
		[EligibilityDate] 		= DOS.[EligibilityDate]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOM
			ON DOM.[PersonsMapperID] = DOS.[PersonsMapperID]
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[ErrorFlag] IS NULL
AND		DOS.[MemberRelationShip] = 'M'							-- Subscriber
AND		(
			DOS.[ActionFlag] IS NULL OR
			DOS.[ActionFlag] NOT LIKE 'T%'
		)
AND		DOM.[ErrorFlag] IS NULL
AND		DOM.[MemberRelationShip] != 'M'							-- Members


--Change the Student Status
SET @dteCurrentDate = GetDate()

DECLARE StudentCursor CURSOR FOR

SELECT 	DO.[RecordID], 
		CAST(DO.[MemberDateOfBirth] AS datetime),
		D.[eeDependentStatusID]
FROM 	DataOutBelcanC01AnthemSubscriber AS DO
		INNER JOIN DependentsCampus AS D
			ON D.[MapperID] = DO.[DependentsMapperID]
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[MemberDateOfBirth] IS NOT NULL
	
OPEN StudentCursor

FETCH NEXT FROM StudentCursor INTO @intRecordID, @dteTempDate, @inteeDependentStatusID

WHILE @@FETCH_STATUS = 0
	BEGIN
		SET @intAge = 0
		
		EXEC sp_br_CalculateAge  @dteTempDate, @dteCurrentDate, @intAge OUTPUT
		
		BEGIN
			UPDATE 	DataOutBelcanC01AnthemSubscriber
			SET 	[MemberIsAStudent] = 
						CASE
							WHEN @intAge >= 19 THEN
								CASE 
									WHEN @inteeDependentStatusID IN (3, 4) THEN 'Y'
									ELSE 'N'
								END
							ELSE 'N'
						END
			WHERE 	[RecordID] = @intRecordID
		END

		FETCH NEXT FROM StudentCursor INTO @intRecordID, @dteTempDate, @inteeDependentStatusID
	END

CLOSE StudentCursor
DEALLOCATE StudentCursor


/**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************	
--		Log the Changes if we are not running in Test Mode
**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************/
EXEC dbo.sp_br_ArchiveDataOut	@intEmployersID, 
								@intJobsID,
								@intTestMode,
								1,
								1

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END
	

RETURN


ERRORHANDLER:
	/**********************************************************************************************	
	--		ROLL BACK the Transaction
	**********************************************************************************************/
	IF @@TRANCOUNT > @intBaseTranCount
		ROLLBACK TRANSACTION
		
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem with tracking the changes process'
			WHEN 3 THEN 'Error There was a Problem Insert the New Record into the History Table.'
			WHEN 4 THEN 'Error There was a Problem Delete the Old Record from the Table.'
			WHEN 5 THEN 'Error There was a Problem Insert the Records into the ArchiveTermd Table.'
			WHEN 6 THEN 'Error There was a Problem Updating the CoverageEndDate.'
			WHEN 7 THEN 'Error There was a Problem Error The Records that did not get converted to the CoverageEndDate.'
			WHEN 8 THEN 'Error There was a Problem Error the records that we have already sent as Termd.'
			WHEN 9 THEN 'Error There was a Problem Set TerminationDate for termed records.'
			WHEN 10 THEN 'Error There was a Problem Set EligibilityDate for termed records.'
			WHEN 11 THEN 'Error There was a Problem Set ErrorFlag for Dependent TC records.'
			WHEN 12 THEN 'Error There was a Problem Set ErrorFlag for Non Spouse Dependent TC records.'
			WHEN 13 THEN 'Error There was a Problem Set ErrorFlag for Spouse Dependent TC records.'
			WHEN 14 THEN 'Error There was a Problem Set ErrorFlag for Duplicate Dependent TC records.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

