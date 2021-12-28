CREATE PROCEDURE stage.sp_Sync_InsertUpdate_mapJobsESOFieldConfig
								(
	@mapJobsESOFieldConfigID	int, 
	@mapJobsID					int,
	@mapESOMasterFieldID		int,
	@ExcelPosition				varchar(5),
	@FieldOrder					int
								)


AS


/******************************************************************
Purpose :	This Proc will Insert data from mapJobsESOFieldConfig into new Mapper region

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins	01/26/2009	

History:	

Notes:		


*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


INSERT INTO mapJobsESOFieldConfig(
	[mapJobsESOFieldConfigID], 
	[mapJobsID], 
	[mapESOMasterFieldID],
	[ExcelPosition],
	[FieldOrder]
	)
VALUES(
	@mapJobsESOFieldConfigID		, 
	@mapJobsID			, 
	@mapESOMasterFieldID		,
	@ExcelPosition,
	@FieldOrder
	)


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
			WHEN 1 THEN 'Error There was a Problem Inserting data into mapJobsESOFieldConfig'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
