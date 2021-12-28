CREATE PROCEDURE stage.sp_Sync_InsertUpdate_mapTables
								(
	@mapTablesID		int, 
	@IsTempTable		bit, 
	@TableName			varchar(50), 
	@ArchiveTableName	varchar(50),
	@HistoryTableName	varchar(75),
	@ExternalTableName	varchar(50),
	@mapRecordTypesID	int,
	@ArchiveData		int,
	@mapTableTypeID		int
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	Richard Collins		1/17/2008	Modified
			Added column for ArchiveData
			
			Richard Collins		2/04/2008	Modified
			Added column for mapTableTypeID
			

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


IF NOT EXISTS(SELECT mapTablesID FROM mapTables WHERE mapTablesID = @mapTablesID)
	BEGIN

		INSERT INTO mapTables(
			[mapTablesID], 
			[IsTempTable], 
			[TableName], 
			[ArchiveTableName], 
			[HistoryTableName], 
			[ExternalTableName], 
			[mapRecordTypesID],
			[ArchiveData],
			[mapTableTypeID]
			)
		VALUES(
			@mapTablesID,
			@IsTempTable,
			@TableName,
			@ArchiveTableName,
			@HistoryTableName,
			@ExternalTableName,
			@mapRecordTypesID,
			@ArchiveData,
			@mapTableTypeID
			)

	END
/*
ELSE
	BEGIN
	
		--Update
	
	END
*/
		


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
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
