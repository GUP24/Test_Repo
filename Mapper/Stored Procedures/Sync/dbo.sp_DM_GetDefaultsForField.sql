CREATE PROCEDURE stage.sp_DM_GetDefaultsForField
								(
								@varInsertFieldName			varchar(255),
								@intUseDefaults				int				OUTPUT,
								@intDMMapTypeID				int				OUTPUT,
								@varSelectTableName			varchar(255)	OUTPUT,
								@varSelectTableAlias		varchar(255)	OUTPUT,
								@varSelectFieldName			varchar(255)	OUTPUT,
								@varSelectConstant			varchar(255)	OUTPUT,
								@varSelectSpecialFieldData	varchar(MAX)	OUTPUT
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	Richard Collins				02/12/2008
			Removed invalid SEt statement causing SQL 2005 to not execute SP

			Scott Powell				11/15/2016
			Increase size of fields for QC206665, 206666, 206667 due to increase 
			size of from,where and special field data. 

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


--Set the Default value for this flag
SET	@intUseDefaults = 0

-- Removed by RWC on 02/12/2008
--SEt	

IF EXISTS (Select	InsertFieldName
			FROM	mapDMFieldConfigDefault
			WHERE	InsertFieldName = @varInsertFieldName)
	BEGIN
	
	SELECT	@intDMMapTypeID = [mapDMMapTypeID], 
			@varSelectTableName = [SelectTableName], 
			@varSelectTableAlias = [SelectTableAlias], 
			@varSelectFieldName = [SelectFieldName], 
			@varSelectConstant = [SelectConstant], 
			@varSelectSpecialFieldData = [SelectSpecialFieldData]
	FROM 	mapDMFieldConfigDefault
	WHERE	InsertFieldName = @varInsertFieldName
	
	
	--Defaults were found and set - to we will use them.
	SET		@intUseDefaults = 1
	
	END
	
RETURN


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
