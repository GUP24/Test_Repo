CREATE PROCEDURE stage.sp_config_InsertFieldFormatItem
								(
								@intFileFormatID 	as int,
								@varFieldName		as varchar(50),
								@intFieldOrder		as int,
								@intFieldSize		as int
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@intTablesID	int




IF NOT EXISTS (SELECT	*
				FROM	mapFieldFormats
				WHERE	mapFileFormatsID = @intFileFormatID
				AND		FieldName = @varFieldName)
	BEGIN
		--Get the TableID
		SELECT	DISTINCT @intTablesID = mapTablesID
		FROM	mapFieldFormats
		WHERE	mapFileFormatsID = @intFileFormatID
		
		--Insert the Value into the Table
		INSERT INTO [mapFieldFormats]
			(
				--[mapFieldFormatsID], 
				[mapFileFormatsID], 
				[mapTablesID], 
				[FieldName], 
				[FieldOrder], 
				[Length], 
				[PositionStart], 
				--[Justification], 
				[FileActive], 
				[TableFieldLength], 
				[TableActive], 
				[ZeroPad], 
				[CompareChanges]--, 
				--[HeaderName], 
				--[MinLength], 
				--[mapRequiredID], 
				--[mapFieldTypeID], 
				--[mapDataElementID]
			)
		VALUES
			(
				--<mapFieldFormatsID,int,>,
				@intFileFormatID, 
				@intTablesID, 
				@varFieldName, 
				@intFieldOrder, 
				0, 
				0, 
				--<Justification,char(1),>, 
				0, 
				@intFieldSize, 
				1, 
				0, 
				0--, 
				--<HeaderName,varchar(255),>, 
				--<MinLength,int,>, 
				--<mapRequiredID,int,>, 
				--<mapFieldTypeID,int,>, 
				--<mapDataElementID,int,>
			)	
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
