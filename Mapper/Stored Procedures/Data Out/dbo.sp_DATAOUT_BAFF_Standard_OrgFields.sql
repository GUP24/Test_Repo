create procedure stage.sp_DATAOUT_BAFF_Standard_OrgFields
								(
								@intEmployersID 	as int, 
								@intJobsID 			as int,
								@intFileLoadLogID	as int,
								@intMinValue 		as int,
								@intMaxValue 		as int
								)

AS


/******************************************************************
Purpose :	This Proc will Extract the OrgFields from the camOrgField31 Table
			and put it in the DataOutBAFF Table

Inputs  :   EmployersID
			JobID
			@intMinValue 	= The Min Org Number (1)
			@intMaxValue	= The Max Org Number (9)
Returns :   None

Authors	:	Christopher Richards		7/20/2002

History:	Richard W Collins			08/23/2005	
			Removed TRUNC. and Replaced with DELETE FROM

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@intFieldCount	int
DECLARE	@varSQL 		varchar(5000)

SET NOCOUNT ON 

SET @intFieldCount = @intMinValue

DELETE FROM DataOutBAFFOrgField

WHILE @intFieldCount < @intMaxValue + 1
	BEGIN
			
	/************************************************************
	-- Insert new DataOutBAFFOrgField Data 
	************************************************************/
	SET	@varSQL = 'INSERT INTO DataOutBAFFOrgField
					(
						[mapEmployersID],
						[mapJobsID],
						[mapFileLoadLogID],
						--[RecordID],
						[PersonsID],
						[PersonsMapperID],
						[DependentsMapperID],
						[MapperID],
						[RecordType],
						[OrgFieldCode],
						[OgrFieldCodeDesc],
						[DataChangeDate],
						[ErrorFlag],
						[ActionFlag] 
					)
					(
						SELECT	
								' + CAST(@intEmployersID as varchar) + ',	--[mapEmployersID],
								' + CAST(@intJobsID as varchar) + ',		--[mapJobsID],
								' + CAST(@intFileLoadLogID as varchar) + ',	--[mapFileLoadLogID],
								--[RecordID],							--[RecordID],
								NULL,			  						--[PersonsID],
								NULL,		  							--[PersonsMapperID],
								NULL,	  								--[DependentsMapperID],
								NULL,				  					--[MapperID],
								''O' + CAST(@intFieldCount as char(1)) + ''',	--[RecordType],
								COFV.[EmployerKey],						--[OrgFieldCode],
								COFV.[OrgFieldValue],					--[OgrFieldCodeDesc],
								COFV.[DataChangeDate],					--[DataChangeDate],
								NULL,			  						--[ErrorFlag],
								NULL 			  						--[ActionFlag] 
						FROM	camOrgFieldsValues31 AS COFV
								INNER JOIN camEmployers45 AS CE ON CE.EmployersID = COFV.EmployersID
								INNER JOIN camEmployerOrgLabel45 CEL ON CE.EmployersID = CEL.EmployersID
											AND UPPER(LTRIM(RTRIM(COFV.OrgFieldLabel))) = UPPER(LTRIM(RTRIM(CEL.OrgField' + CAST(@intFieldCount as char(1)) + 'Label)))
						WHERE	CE.EmployerKey = ' + CAST(@intEmployersID as varchar) + '
					)'

		
		--PRINT (@varSQL)
		EXEC (@varSQL)

		IF @@ERROR != 0
			BEGIN
				SET @intError = 2

				GOTO ERRORHANDLER
			END

		SET @intFieldCount = @intFieldCount + 1
	END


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
			WHEN 1 THEN 'Error There was a Problem Converting the OrgFields Values'
			WHEN 2 THEN 'Error There was a Problem in the Loop for the OrgField Conversion'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
