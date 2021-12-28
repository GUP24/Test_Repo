create procedure stage.sp_DataIO_Copy_DataIO_Inbound_to_Outbound_Member
							(
								@intJobID 				int,
								@intJobRunLogID			int,
								@intDirectionFlagSource	int,
								@intDirectionFlagDest	int
							)


AS


/******************************************************************
Purpose :	This Proc will copy the member demographic DataIO table(s).
			Table(s): DataIOMember, DataIOMemberAdditionalInfo, DataIOSalary

Inputs  :   mapJobID
			mapJobRunLogID
			mapDirectionFlag (source)
			mapDirectionFlag (destination)
		
Returns :   None

Authors	:	Bobby Viall			08/19/2010

History	:	Bobby Viall			04/08/2011  
				-Added DataIOMemberCustomBenefit, DataIOMemberCustomDemographic, DataIOMemberCustomEmployment, DataIOMemberCustomHR
			
			Bobby Viall			04/28/2011  
				-Added DataIOMemberBusinessUnit, DataIOMemberRegion

Notes	:	

*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(2000)
DECLARE	@varSPName			varchar(100)
DECLARE @varLogMsg			varchar(255)

SET		@varSPName = 'sp_DataIO_Copy_DataIO_Inbound_to_Outbound_Member'


SET		@varLogMsg = 'Copy the DataIOMember table'

SELECT	*
INTO	#tmpDataIOMember
FROM	DataIOMember
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource
	
UPDATE	#tmpDataIOMember
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= @intDirectionFlagDest

ALTER TABLE #tmpDataIOMember DROP COLUMN mapRecordID

INSERT INTO	DataIOMember
SELECT	*
FROM	#tmpDataIOMember

DROP TABLE	#tmpDataIOMember

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END



SET		@varLogMsg = 'Copy the DataIOMemberAdditionalInfo table'

SELECT	*
INTO	#tmpDataIOMemberAdditionalInfo
FROM	DataIOMemberAdditionalInfo
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource
	
UPDATE	#tmpDataIOMemberAdditionalInfo
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= @intDirectionFlagDest



ALTER TABLE #tmpDataIOMemberAdditionalInfo DROP COLUMN mapRecordID

INSERT INTO	DataIOMemberAdditionalInfo
SELECT	*
FROM	#tmpDataIOMemberAdditionalInfo

DROP TABLE	#tmpDataIOMemberAdditionalInfo

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
	END
	


SET		@varLogMsg = 'Copy the DataIOSalary table '

SELECT	*
INTO	#tmpDataIOSalary
FROM	DataIOSalary
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource
	
UPDATE	#tmpDataIOSalary
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= @intDirectionFlagDest


ALTER TABLE #tmpDataIOSalary DROP COLUMN mapRecordID


INSERT INTO	DataIOSalary
SELECT	*
FROM	#tmpDataIOSalary

DROP TABLE	#tmpDataIOSalary

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 3
		GOTO ERRORHANDLER
	END
	


SET		@varLogMsg = 'Copy the DataIOMemberCustomBenefit table '

SELECT	*
INTO	#tmpDataIOMemberCustomBenefit
FROM	DataIOMemberCustomBenefit
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource
	
UPDATE	#tmpDataIOMemberCustomBenefit
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= @intDirectionFlagDest


ALTER TABLE #tmpDataIOMemberCustomBenefit DROP COLUMN mapRecordID


INSERT INTO	DataIOMemberCustomBenefit
SELECT	*
FROM	#tmpDataIOMemberCustomBenefit

DROP TABLE	#tmpDataIOMemberCustomBenefit

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 4
		GOTO ERRORHANDLER
	END
	


SET		@varLogMsg = 'Copy the DataIOMemberCustomDemographic table '

SELECT	*
INTO	#tmpDataIOMemberCustomDemographic
FROM	DataIOMemberCustomDemographic
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource
	
UPDATE	#tmpDataIOMemberCustomDemographic
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= @intDirectionFlagDest


ALTER TABLE #tmpDataIOMemberCustomDemographic DROP COLUMN mapRecordID


INSERT INTO	DataIOMemberCustomDemographic
SELECT	*
FROM	#tmpDataIOMemberCustomDemographic

DROP TABLE	#tmpDataIOMemberCustomDemographic

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 5
		GOTO ERRORHANDLER
	END
	


SET		@varLogMsg = 'Copy the DataIOMemberCustomEmployment table '

SELECT	*
INTO	#tmpDataIOMemberCustomEmployment
FROM	DataIOMemberCustomEmployment
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource
	
UPDATE	#tmpDataIOMemberCustomEmployment
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= @intDirectionFlagDest


ALTER TABLE #tmpDataIOMemberCustomEmployment DROP COLUMN mapRecordID


INSERT INTO	DataIOMemberCustomEmployment
SELECT	*
FROM	#tmpDataIOMemberCustomEmployment

DROP TABLE	#tmpDataIOMemberCustomEmployment

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 6
		GOTO ERRORHANDLER
	END
	


SET		@varLogMsg = 'Copy the DataIOMemberCustomHR table '

SELECT	*
INTO	#tmpDataIOMemberCustomHR
FROM	DataIOMemberCustomHR
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource
	
UPDATE	#tmpDataIOMemberCustomHR
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= @intDirectionFlagDest


ALTER TABLE #tmpDataIOMemberCustomHR DROP COLUMN mapRecordID


INSERT INTO	DataIOMemberCustomHR
SELECT	*
FROM	#tmpDataIOMemberCustomHR

DROP TABLE	#tmpDataIOMemberCustomHR

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 7
		GOTO ERRORHANDLER
	END
	


SET		@varLogMsg = 'Copy the DataIOMemberBusinessUnit table '

SELECT	*
INTO	#tmpDataIOMemberBusinessUnit
FROM	DataIOMemberBusinessUnit
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource
	
UPDATE	#tmpDataIOMemberBusinessUnit
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= @intDirectionFlagDest


ALTER TABLE #tmpDataIOMemberBusinessUnit DROP COLUMN mapRecordID


INSERT INTO	DataIOMemberBusinessUnit
SELECT	*
FROM	#tmpDataIOMemberBusinessUnit

DROP TABLE	#tmpDataIOMemberBusinessUnit

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 8
		GOTO ERRORHANDLER
	END
	


SET		@varLogMsg = 'Copy the DataIOMemberRegion table '

SELECT	*
INTO	#tmpDataIOMemberRegion
FROM	DataIOMemberRegion
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource
	
UPDATE	#tmpDataIOMemberRegion
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= @intDirectionFlagDest


ALTER TABLE #tmpDataIOMemberRegion DROP COLUMN mapRecordID


INSERT INTO	DataIOMemberRegion
SELECT	*
FROM	#tmpDataIOMemberRegion

DROP TABLE	#tmpDataIOMemberRegion

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 9
		GOTO ERRORHANDLER
	END



		

RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error - There was a problem copying DataIOMember records. '
			WHEN 2 THEN 'Error - There was a problem copying DataIOMemberAdditionalInfo records. '
			WHEN 3 THEN 'Error - There was a problem copying DataIOSalary records. '
			WHEN 4 THEN 'Error - There was a problem copying DataIOMemberCustomBenefit records. '
			WHEN 5 THEN 'Error - There was a problem copying DataIOSalary records. '
			WHEN 6 THEN 'Error - There was a problem copying DataIOMemberCustomEmployment records. '
			WHEN 7 THEN 'Error - There was a problem copying DataIOMemberCustomHR records. '
			WHEN 8 THEN 'Error - There was a problem copying DataIOMemberBusinessUnit records. '
			WHEN 9 THEN 'Error - There was a problem copying DataIOMemberRegion records. '
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
