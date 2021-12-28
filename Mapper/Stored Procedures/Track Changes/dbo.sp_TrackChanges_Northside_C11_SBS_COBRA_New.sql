CREATE PROCEDURE stage.sp_TrackChanges_Northside_C11_SBS_COBRA_New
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

Authors	:	Hung Bui			10/15/2002

History:	Hung Bui			10/15/2002		Created

			Thuy Bui			07/07/2005		Need to use sp_br_ArchiveDataOut to log non change record to the history

Notes:		

Sample:

exec 	sp_TrackChanges_Northside_C11_SBS_COBRA_New	24, 248, 1, -1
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

	SET @intEmployersID 		= 24
	SET @intJobsID 				= 248
	SET	@intTestMode			= 1
	SET	@intFileLoadLogID		= -1
*/

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT


/*********************************************
--Flag the New Records with a N
*********************************************/
EXEC sp_Change_Mark_New_Records		@intEmployersID, @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

UPDATE	DOS
SET		RecordType = ActionFlag
FROM	DataOutNorthsideC11COBRANewSubscriber AS DOS
WHERE	[ActionFlag] IS NOT Null


UPDATE	DOD
SET		RecordType = ActionFlag
FROM	DataOutNorthsideC11COBRANewDependent AS DOD
WHERE	[ActionFlag] IS NOT Null
	

UPDATE	DOS
SET		RecordType = 'A',
		ActionFlag = 'A'
FROM	DataOutNorthsideC11COBRANewSubscriber AS DOS
		INNER JOIN DataOutNorthsideC11COBRANewDependent AS DOD
			ON DOD.[PersonsMapperID] = DOS.[PersonsMapperID]
WHERE	DOD.[ActionFlag] IN ('I', 'N')
AND		DOS.[ActionFlag] NOT IN ('I', 'N')


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
	END
	

/**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************	
--				Log the Changes if we are not running in Test Mode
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
		SET @intError = 10

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	/**********************************************************************************************	
	--		ROLL BACK the Transaction
	**********************************************************************************************/
	IF @@TRANCOUNT > @intBaseTranCount
		ROLLBACK TRANSACTION
		
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem executing sp_Change_Mark_New_Records stored procedure.'
			WHEN 2 THEN 'Error There was a Problem marking added records in DataOutNorthsideC11COBRANewSubscriber table.'
			WHEN 4 THEN 'Error There was a Problem inserting records into ArchiveDataOutNorthsideC11COBRANewSubscriberHistory table.'
			WHEN 5 THEN 'Error There was a Problem inserting records into ArchiveDataOutNorthsideC11COBRANewDependentHistory table.'
			WHEN 6 THEN 'Error There was a Problem deleting records from ArchiveDataOutNorthsideC11COBRANewSubscriber table.'
			WHEN 7 THEN 'Error There was a Problem deleting records from ArchiveDataOutNorthsideC11COBRANewDependent table.'
			WHEN 8 THEN 'Error There was a Problem inserting records into ArchiveDataOutNorthsideC11COBRANewSubscriber table.'
			WHEN 9 THEN 'Error There was a Problem inserting records into ArchiveDataOutNorthsideC11COBRANewDependent table.'
			WHEN 10 THEN 'Encountered Unknown Problem.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
