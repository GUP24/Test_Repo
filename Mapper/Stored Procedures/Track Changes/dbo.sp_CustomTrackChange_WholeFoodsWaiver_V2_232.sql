create PROCEDURE stage.[sp_CustomTrackChange_WholeFoodsWaiver_V2_232]
	(  
		@intClientID  		as int,   
		@intJobID    		as int, 
		@intLogLoadID  		as int,  
		@intTestMode  		as int,  
		@intAuditMode  		as int,  
		@intTrackChanges	as int  
	)  

AS

/******************************************************************
Purpose :	This proc will map extracted data for Whole Foods Waiver 

Inputs  :   ClientID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Larry Huse			7/19/18 - TASK0245227

History	:	

Notes	:

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)


SET NOCOUNT ON

SET @varStoredProc = object_name(@@procid)



SET	@varLogMsg	= 'Set ErrorCode = 90 if Restore Archive = -1 and End Date (Field5) != 00000000.'

UPDATE	DO
SET			mapErrorCode = 90
FROM	DataIOGeneric_232 DO
	inner join mapJobsRegistry jr
		on Do.mapJobID = jr.mapJobsID
			and jr.KeyValue = 'RestoreArchiveFromLoadLogID'
			and jr.Value = '-1'
WHERE	DO.mapJobID				= @intJobID
	AND	DO.mapErrorCode			IS NULL
	and DO.Field5 != '00000000'

select @varLogMsg = @varLogMsg + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

SET	@varLogMsg	= 'Set Field9 = Y if mapActionCode = C'


UPDATE	DO
SET			Field9 = 'Y'
FROM	DataIOGeneric_232 DO
WHERE	DO.mapJobID				= @intJobID
	and DO.mapActionCode = 'C'
	AND	DO.mapErrorCode			IS NULL

UPDATE	DO
SET			Field9 = 'N'
FROM	DataIOGeneric_232 DO
	inner join ArchiveDataIOGeneric_232 ADO
		on DO.mapJobID = ADO.mapJobID
			and DO.KeyField1 = ADO.KeyField1
			and DO.KeyField2 = ADO.KeyField2
			and DO.KeyField3 = ADO.KeyField3
			and ADO.Field5 = '00000000'
WHERE	DO.mapJobID				= @intJobID
	and DO.mapActionCode = 'C'
	AND	DO.mapErrorCode			IS NULL
	and DO.Field5 != '00000000'


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

select @varLogMsg = @varLogMsg + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/********************************************************************
Create Open Rows for New Closed records that were not previously open 
********************************************************************/
SET  @varLogMsg = 'Create open rows for closed records.'     

INSERT INTO  DataIOGeneric_232
(
 mapJobID,
 mapJobRunLogID,
 mapDirectionFlag,
 mapSystemID,
 mapClientID,
 mapRecordType,
 mapActionCode,
 KeyField1,
 KeyField2,
 KeyField3,
 Field1,
 Field3,
 Field4,
 Field5,
 Field7,
 Field8,
 Field9
)
Select 
 DO.mapJobID,
 DO.mapJobRunLogID,
 DO.mapDirectionFlag,
 DO.mapSystemID,
 DO.mapClientID,
 DO.mapRecordType,
 'N',
 DO.KeyField1,
 DO.KeyField2,
  DO.Field4 + ' - Open' as KeyField3 ,
-- '00000000',
 DO.Field1,
 DO.Field3,
 DO.Field4,
 '00000000',
 DO.Field7,
 'Open',
 DO.Field9
From DataIOGeneric_232 DO
	Left join ArchiveDataIOGeneric_232 ADO
		on DO.mapJobID = ADO.mapJobID
			and DO.KeyField1 = ADO.KeyField1
			and DO.KeyField2 = ADO.KeyField2
			and ADO.Field8 = 'Open'

WHERE	DO.mapJobID	= @intJobID
and DO.mapActionCode = 'N'
AND	DO.mapErrorCode	IS NULL
and DO.Field8 = 'Closed'
and DO.Field5 != '00000000'
and ADO.KeyField1 is null 


Set @varLogMsg = @varLogMsg + ' - ' + Cast(@@RowCount As VarChar)
Exec sp_dp_LogDataProcessorState   @intJobID, @intLogLoadID, 0, @varSPName, @varLogMsg    

RETURN

ERRORHANDLER:
	--Get the SP Name
	SELECT	@varSPName = object_name(@@PROCID)

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN
GO
dba.stagetodbo
go			   
