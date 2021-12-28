CREATE PROCEDURE stage.sp_DataIO_Copy_DataIO_Inbound_to_Outbound_ClientConfig
							(
								@intJobID 				int,
								@intJobRunLogID			int,
								@intDirectionFlagSource	int,
								@intDirectionFlagDest	int
							)


AS


/******************************************************************
Purpose :	This Proc will copy the client configuration DataIO table(s).
			Table(s): DataIOClientDivision, DataIOClientLocation, DataIOClientDepartment, DataIOClientBenefitClass, DataIOClientBenefitPlan

Inputs  :   mapJobID
			mapJobRunLogID
			mapDirectionFlag (source)
			mapDirectionFlag (destination)
		
Returns :   None

Authors	:	Bobby Viall			08/19/2010

History:	

Notes:

*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(2000)
DECLARE	@varSPName			varchar(100)
DECLARE @varLogMsg			varchar(255)

SET		@varSPName = 'sp_DataIO_Copy_DataIO_Inbound_to_Outbound_ClientConfig'


SET		@varLogMsg = 'Copy the DataIOClientDivision table '

SELECT	*
INTO	#tmpDataIOClientDivision
FROM	DataIOClientDivision
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource
	
UPDATE	#tmpDataIOClientDivision
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= @intDirectionFlagDest


ALTER TABLE #tmpDataIOClientDivision DROP COLUMN mapRecordID

INSERT INTO	DataIOClientDivision
SELECT	*
FROM	#tmpDataIOClientDivision

DROP TABLE	#tmpDataIOClientDivision

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	


SET		@varLogMsg = 'Copy the DataIOClientLocation table '

SELECT	*
INTO	#tmpDataIOClientLocation
FROM	DataIOClientLocation
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource
	
UPDATE	#tmpDataIOClientLocation
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= @intDirectionFlagDest


ALTER TABLE #tmpDataIOClientLocation DROP COLUMN mapRecordID

INSERT INTO	DataIOClientLocation
SELECT	*
FROM	#tmpDataIOClientLocation

DROP TABLE	#tmpDataIOClientLocation

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
	END



SET		@varLogMsg = 'Copy the DataIOClientDepartment table '

SELECT	*
INTO	#tmpDataIOClientDepartment
FROM	DataIOClientDepartment
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource
	
UPDATE	#tmpDataIOClientDepartment
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= @intDirectionFlagDest


ALTER TABLE #tmpDataIOClientDepartment DROP COLUMN mapRecordID

INSERT INTO	DataIOClientDepartment
SELECT	*
FROM	#tmpDataIOClientDepartment

DROP TABLE	#tmpDataIOClientDepartment

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 3
		GOTO ERRORHANDLER
	END



SET		@varLogMsg = 'Copy the DataIOClientBenefitClass table '

SELECT	*
INTO	#tmpDataIOClientBenefitClass
FROM	DataIOClientBenefitClass
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource
	
UPDATE	#tmpDataIOClientBenefitClass
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= @intDirectionFlagDest

ALTER TABLE #tmpDataIOClientBenefitClass DROP COLUMN mapRecordID

INSERT INTO	DataIOClientBenefitClass
SELECT	*
FROM	#tmpDataIOClientBenefitClass

DROP TABLE	#tmpDataIOClientBenefitClass

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 4
		GOTO ERRORHANDLER
	END



SET		@varLogMsg = 'Move XML data into the DataIOClientBenefitPlan table '

SELECT	*
INTO	#tmpDataIOClientBenefitPlan
FROM	DataIOClientBenefitPlan
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource
	
UPDATE	#tmpDataIOClientBenefitPlan
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= @intDirectionFlagDest

ALTER TABLE #tmpDataIOClientBenefitPlan DROP COLUMN mapRecordID

INSERT INTO	DataIOClientBenefitPlan
SELECT	*
FROM	#tmpDataIOClientBenefitPlan

DROP TABLE	#tmpDataIOClientBenefitPlan

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 5
		GOTO ERRORHANDLER
	END
	
	
	

RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error - There was a problem copying DataIOClientDivision records. '
			WHEN 2 THEN 'Error - There was a problem copying DataIOClientLocation records. '
			WHEN 3 THEN 'Error - There was a problem copying DataIOClientDepartment records. '
			WHEN 4 THEN 'Error - There was a problem copying DataIOClientBenefitClass records. '
			WHEN 5 THEN 'Error - There was a problem copying DataIOClientBenefitPlan records. '
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
