CREATE PROCEDURE stage.sp_TrackChanges_Ptek_C02_MetLife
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
			Chrisotpher Richards	6/17/2003	Modified
												Added Join on CoverageStopDate, and Erroring
												it out when the DO is not NULL
												Therefore we won't send Terms more than once.

Notes:		

Sample:

exec 	sp_TrackChanges_Northside_C10_MGM	24, 246, 1, -1
*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @intBaseTranCount	int
DECLARE	@intRecordID 		int

DECLARE	@varValue	varchar(255)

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


--Error out all the people who have already been sent 2 times (ActionFlag = 2)
UPDATE	DO
SET		ErrorFlag = '-1'
FROM	DataOutPtekC02MetLifeSubscriber DO
		INNER JOIN ArchiveDataOutPtekC02MetLifeSubscriber ADO 
			ON DO.MapperID = ADO.MapperID
			AND DO.mapJobsID = ADO.mapJobsID
			AND	DO.CoverageStopDate1 = ADO.CoverageStopDate1
WHERE	DO.mapJobsID = @intJobsID
AND		DO.CoverageStopDate1 IS NOT NULL
AND		DATEDIFF(d,CAST(
						(
						SUBSTRING(DO.CoverageStopDate1,1,2) + '/' + 
						SUBSTRING(DO.CoverageStopDate1,3,2) + '/' + 
						SUBSTRING(DO.CoverageStopDate1,5,4)
						)
						AS datetime),GETDATE()) > 60


--Error out all the people who have already been sent 2 times (ActionFlag = 2)
UPDATE	DO
SET		ErrorFlag = '-1'
FROM	DataOutPtekC02MetLifeDependent DO
		INNER JOIN ArchiveDataOutPtekC02MetLifeDependent ADO 
			ON DO.MapperID = ADO.MapperID
			AND DO.mapJobsID = ADO.mapJobsID
			AND	DO.CoverageStopDate1 = ADO.CoverageStopDate1
WHERE	DO.mapJobsID = @intJobsID
AND		DO.CoverageStopDate1 IS NOT NULL
AND		DATEDIFF(d,CAST(
						(
						SUBSTRING(DO.CoverageStopDate1,1,2) + '/' + 
						SUBSTRING(DO.CoverageStopDate1,3,2) + '/' + 
						SUBSTRING(DO.CoverageStopDate1,5,4)
						)
						AS datetime),GETDATE()) > 60


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

/**********************************************************************************************	
--		Set Coverage End Date for termed records
**********************************************************************************************/
SET		@varValue = CAST(GETDATE() as varchar)

exec 	sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
							@intJobsID 				= @intJobsID,
							@varTableName			= 'DataOutPtekC02MetLifeSubscriber',
							@varActionFlag			= 'T',
							@varDOFieldName			= 'CoverageStopDate1',
							@intCoverageDate		= 1,
							@varCampusVersionTable	= '45',
							@varDateMinus1Day		= 'CoverageBeginDate',
							@varProductEmployerKey	= '1',
							@varDateForNulls		= @varValue,
							@intConvertDateFormat	= 999
							
exec 	sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
							@intJobsID 				= @intJobsID,
							@varTableName			= 'DataOutPtekC02MetLifeDependent',
							@varActionFlag			= 'T',
							@varDOFieldName			= 'CoverageStopDate1',
							@intCoverageDate		= 2,
							@varCampusVersionTable	= '45',
							@varDateMinus1Day		= 'CoverageBeginDate',
							@varProductEmployerKey	= '1',
							@varDateForNulls		= @varValue,
							@intConvertDateFormat	= 999

/**********************************************************************************************	
--				Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory	= 1,
							@intLogErrorsToArchive 	= 1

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
			WHEN 10 THEN 'Encountered Unknown Problem.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
