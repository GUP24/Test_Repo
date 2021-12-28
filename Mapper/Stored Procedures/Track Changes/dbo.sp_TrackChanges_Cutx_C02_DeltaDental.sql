CREATE PROCEDURE stage.sp_TrackChanges_Cutx_C02_DeltaDental
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes between the Delta Dental Files


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	Christopher Richards		$Date		Created
			Thuy Bui					08/25/2003	Modified
													Removed "AND		DO.ActionFlag IS NULL"
													from logic that err record that already sent
													as termed.
			
			Christopher Richards		09/03/2003	Modified
													Added Standards to Track Changes
													Made the TC mean something
													Added term logic to T's
													DataOut is no longer pulling Opt Out's

			Thuy Bui					12/15/2003	Modified
													Put this line back
													--AND		DOA.ActionFlag IS NULL	--Make sure this record is from the Active Pull
													because otherwise we're doing a self join

			Thuy Bui					04/27/2004	Modified
													Changed termination from being sent one time to 30 days.

			Thuy Bui					06/08/2004	Modified
													Deirdre Dwane <ddwane>, 6/8/2004: 
													There can be no reason for sending term records three years out of 
													date to a carrier. If the logic requires that they are pulled for our 
													file then we need to have an addition stepp to pull all 2001, 2002 and
													2003 terms off the file before we send it out. Thanks

			Thuy Bui					07/21/2004	Corrected bug in not sending termination after 30 days.

			Thuy Bui					02/15/2005	Corrected bug in not not stamping termination date for dependents
			
			Thuy Bui					06/16/2005	Per my conversation w/ Sharon, I'll correct 
													sp_TrackChanges_Cutx_C02_DeltaDental so that we will not send 
													termination record for people w/ opt out option.
													
			Richard W Collins			02/16/2006	TD #1091, for TC Records the term date logic was not populating the term date
													when the active record is flagged as a change record.  Removed custom code and added
													standard term date calls using TC.										

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@intRecordID 		int

DECLARE	@dtProductPlanStartDate	datetime

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE @intTestMode 		as int
	DECLARE @intFileLoadLogID	as int

	SET 	@intEmployersID 	= 17
	SET 	@intJobsID 			= 131
	SET 	@intTestMode 		= 1
	SET 	@intFileLoadLogID 	= -1
*/

/*
Mark records that changed and Termd
*********************************************/
EXEC sp_Change_Mark_New_Records		@intEmployersID, 
									@intJobsID, 
									@vcAdditionalClause	= '',
									@intAddBackTerm		= 1,
									@intAddBackChange	= 1


/**********************************************************************************************	
--				Update the CoverageEndDate
**********************************************************************************************/
DECLARE	@varValue	varchar(255)
SET		@varValue = CAST(GETDATE() as varchar)

EXEC 	sp_TC_StampTermDate			@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutCuTxC02DeltaDental',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'TerminationDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '40',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '2',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 112


EXEC 	sp_TC_StampTermDate			@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutCuTxC02DeltaDental',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'TerminationDate',
									@intCoverageDate		= 2,
									@varCampusVersionTable	= '40',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '2',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 112

/**********************************************************************************************	
				TD #1091
				Mark CoverageEndDate on TC Records as well
**********************************************************************************************/
EXEC 	sp_TC_StampTermDate			@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutCuTxC02DeltaDental',
									@varActionFlag			= 'TC',
									@varDOFieldName			= 'TerminationDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '40',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '2',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 112


EXEC 	sp_TC_StampTermDate			@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutCuTxC02DeltaDental',
									@varActionFlag			= 'TC',
									@varDOFieldName			= 'TerminationDate',
									@intCoverageDate		= 2,
									@varCampusVersionTable	= '40',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '2',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 112

--Get the Term Date for the Option that was changed
/*

-- Replaced by code above per TD #1091

UPDATE	DOT
SET		TerminationDate = DATEADD(dd, -1, CAST(DOA.EffectiveDate as datetime))
FROM	DataOutCuTxC02DeltaDental DOT
		INNER JOIN DataOutCuTxC02DeltaDental DOA	ON	DOT.mapJobsID 	= 	DOA.mapJobsID
													AND	DOT.MapperID 	= 	DOA.MapperID
WHERE	DOT.mapJobsID = @intJobsID
AND		ISNULL(DOT.ActionFlag, '') = 'TC'
AND		DOA.ActionFlag IS NULL	--Make sure this record is from the Active Pull
*/

UPDATE	DOT
SET		TerminationDate = GETDATE()
FROM	DataOutCuTxC02DeltaDental DOT
WHERE	DOT.mapJobsID = @intJobsID
AND		ISNULL(DOT.ActionFlag, '') = 'TC'
AND		DOT.TerminationDate IS NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 6
		GOTO ERRORHANDLER
	END


--Change the Date Format for the Records that were added
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCuTxC02DeltaDental', 'TerminationDate',	112


/**********************************************************************************************	
--		Error The Records that did not get converted to the CoverageEndDate
**********************************************************************************************/
/*
UPDATE	DO
SET		ErrorFlag = 1
FROM	DataOutCuTxC02DeltaDental DO
WHERE	DO.mapJobsID = @intJobsID
AND		DO.TerminationDate IS NULL
AND		DO.ActionFlag = 'TC'

--Insert the Errors into the Error Table
DECLARE Csr CURSOR FOR
SELECT 	RecordID
FROM	DataOutCuTxC02DeltaDental
WHERE   mapJobsID = @intJobsID
AND		TerminationDate IS NULL
AND		ActionFlag = 'TC'

SET NOCOUNT ON
OPEN Csr
FETCH NEXT FROM Csr INTO @intRecordID
WHILE (@@fetch_status <> -1)
BEGIN

    IF (@@FETCH_STATUS <> -2)

    BEGIN

		exec sp_map_InsertError		@intJobsID,
									'sp_ec_BlueOval_C03_NoCovRec',
									@intRecordID,
									'TerminationDate',
									'DataOutCuTxC02DeltaDental'
    END
    FETCH NEXT FROM Csr INTO @intRecordID
    
END
CLOSE Csr
DEALLOCATE Csr

IF @@ERROR != 0 
	BEGIN
	SET @intError = 7
	GOTO ERRORHANDLER
	END

*/

/**********************************************************************************************	
--		Error the records that we have already sent as Termd
**********************************************************************************************/
/*
UPDATE	DO
SET		ErrorFlag = 2
FROM	DataOutCuTxC02DeltaDental DO
		INNER JOIN ArchiveDataOutCuTxC02DeltaDental ADO 
			ON	DO.mapJobsID = ADO.mapJobsID
			AND	DO.MapperID = ADO.MapperID
			AND ISNULL(DO.[TerminationDate], '') != ISNULL(ADO.[TerminationDate], '')
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ErrorFlag IS NULL
AND		(
			-- DATEDIFF(d,CAST(DO.TerminationDate as datetime), CAST(ADO.TerminationDate as datetime)) = 0
			DATEDIFF(d, CAST(ADO.TerminationDate as datetime), CAST(DO.TerminationDate as datetime)) > 30
			AND	DO.TerminationDate IS NOT NULL
			AND	ADO.TerminationDate IS NOT NULL
		)
*/
EXEC	[dbo].[sp_br_DoNotSendTerm] @intJobsID		= @intJobsID,
									@vcTableName	= 'DataOutCuTxC02DeltaDental',
									@vcColumnName	= 'TerminationDate',
									@intTimeOrDays	= 30

IF @@ERROR != 0 
	BEGIN
		SET @intError = 8
		GOTO ERRORHANDLER
	END


/**********************************************************************************************	
		Error the records that have TerminationDate > ProductPlanStartDate
**********************************************************************************************/
/*
Sharon Sneed <ssneed>, 2/16/2005: 
I think this is the same issue we had on another interface where we were trying to do something during AE. 
We decided to remove it. I don't think we need it.

SELECT	@dtProductPlanStartDate = ProductPlanStartDate
FROM	camProducts
WHERE	EmployerKey = '2'


UPDATE	DO
SET		ErrorFlag = 3
FROM	DataOutCuTxC02DeltaDental DO
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ErrorFlag IS NULL
AND		(
			DATEDIFF(d, CAST(@dtProductPlanStartDate AS datetime), CAST(DO.[TerminationDate] AS datetime)) > 0
		)
		
IF @@ERROR != 0 
	BEGIN
		SET @intError = 8
		GOTO ERRORHANDLER
	END
*/


/**********************************************************************************************	
		we will not send termination record for people w/ opt out option.
**********************************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 2
FROM	DataOutCuTxC02DeltaDental AS DO
		INNER JOIN ArchiveDataOutCuTxC02DeltaDental AS ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
															AND	ADO.[MapperID]		=	DO.[MapperID]
															AND	
																(
																	ISNULL(ADO.[ActionFlag], '') 	LIKE 'T%' OR
																	ADO.[TerminationDate]			IS NOT NULL
																)
		INNER JOIN PersonCoverage40 AS PC					ON	PC.[mapJobsID]		=	DO.[mapJobsID]
															AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts AS PROD						ON	PROD.[ProductsID]	=	PC.[ProductsID]
															AND	PROD.[EmployerKey]	=	'2'
		INNER JOIN camOptions OPT 							ON 	OPT.[ProductsID] 	= 	PC.ProductsID
															AND	OPT.[OptionsID] 	= 	PC.[OptionsID]
															AND OPT.[OptOutFlag]	= 	1
WHERE	DO.[mapJobsID] = @intJobsID
AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'


/**********************************************************************************************	
		Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory	= 1,
							@intLogErrorsToArchive 	= 1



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
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
