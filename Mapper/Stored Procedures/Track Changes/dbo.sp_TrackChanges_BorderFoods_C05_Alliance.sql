CREATE PROCEDURE stage.sp_TrackChanges_BorderFoods_C05_Alliance
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes between the Weekly SBS COBRA New Hires Files


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards	2/7/2003

History:	Christopher Richards	2/7/2003	Created

Notes:		

Sample:

exec 	sp_TrackChanges_Northside_C10_MGM	24, 246, 1, -1
*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @intBaseTranCount	int
DECLARE	@intRecordID 		int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intTestMode		int
	DECLARE	@intFileLoadLogID	int

	SET @intEmployersID 		= 29
	SET @intJobsID 				= 342
	SET	@intTestMode			= 1
	SET	@intFileLoadLogID		= -1
*/

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT


/*********************************************
--Flag the New Records with a N
*********************************************/
EXEC sp_Change_Mark_New_Records		@intEmployersID, 
									@intJobsID, 
									@vcAdditionalClause	= '',
									@intAddBackTerm		= 1,
									@intAddBackChange	= 0


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

/**********************************************************************************************	
--		Set Coverage End Date for termed records
**********************************************************************************************/
-- Medical
UPDATE 	DO
SET 	[DateOfTerm] = ISNULL(DATEADD(day, -1, PC.[CoverageBeginDate]), GetDate())
FROM	DataOutBorderFoodsC05Alliance401K DO
		LEFT JOIN (
			Persons45 AS P			
			INNER JOIN PersonCoverage45 AS PC	ON P.[PersonsID] = PC.[PersonsID]
			INNER JOIN camProducts AS PROD		ON PROD.[ProductsID] = PC.[ProductsID]
			) 									ON DO.MapperID = P.MapperID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'T'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 6
		GOTO ERRORHANDLER
	END

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC05Alliance401K', 'DateOfTerm',	101


/**********************************************************************************************	
--				Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory	= 1

IF @@ERROR != 0 
	BEGIN
		SET @intError = 10

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem executing sp_Change_Mark_New_Records stored procedure.'
			WHEN 2 THEN 'Error There was a Problem inserting termed records into DataOutNorthsideC10MGM table.'
			WHEN 3 THEN 'Error There was a Problem inserting termed records into DataOutNorthsideQCDDependent table.'
			WHEN 4 THEN 'Error There was a Problem inserting records into DataOutNorthsideC10MGMHistory table.'
			WHEN 5 THEN 'Error There was a Problem inserting records into DataOutNorthsideQCDDependentHistory table.'
			WHEN 6 THEN 'Error There was a Problem deleting records from ArchiveDataOutNorthsideC10MGM table.'
			WHEN 7 THEN 'Error There was a Problem deleting records from ArchiveDataOutNorthsideQCDDependent table.'
			WHEN 8 THEN 'Error There was a Problem inserting records into ArchiveDataOutNorthsideC10MGM table.'
			WHEN 9 THEN 'Error There was a Problem inserting records into ArchiveDataOutNorthsideQCDDependent table.'
			WHEN 10 THEN 'Encountered Unknown Problem.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
