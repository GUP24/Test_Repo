if exists (select * from sysobjects where id = object_id(N'[dbo].[map_GetOptionsLevelsTextForEmployer]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[map_GetOptionsLevelsTextForEmployer]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO



CREATE procedure dbo.map_GetOptionsLevelsTextForEmployer
				(
				@intEmployersID int,
				@intNextYear	int = 0
				)

/*******************************************************************************************
	PURPOSE:	This will return the BAFF Codes for an Employer

	INPUT:		@intmapJobsID		map Job ID
								
	OUTPUT:		Error code

	AUTHORS:	Christopher Richards	
				
********************************************************************************************/

AS

SET NOCOUNT ON

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)


/*******************************************************************************
Get the Product BAFF codes
*******************************************************************************/
IF	@intNextYear = 0
	BEGIN

	SELECT 	DISTINCT OLT.* 
	FROM 	OptionsLevels OL
			INNER JOIN OptionsLevelsText OLT ON OL.OptionsID = OLT.OptionsID
											AND OL.LevelFlag = OLT.LevelFlag
	WHERE 	OLT.EmployersID = @intEmployersID 
	ORDER BY 
			OLT.LevelFlag ASC
			

	END
ELSE
	BEGIN
	
	SELECT 	DISTINCT OLT.* 
	FROM 	NextYearOptionsLevels OL
			INNER JOIN NextYearOptionsLevelsText OLT ON OL.OptionsID = OLT.OptionsID
											AND OL.LevelFlag = OLT.LevelFlag
	WHERE 	OLT.EmployersID = @intEmployersID 
	ORDER BY 
			OLT.LevelFlag ASC
			

	END
	



IF @@ERROR != 0 
	BEGIN
	SET @intError = 1
	GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'General Error'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GO
GRANT EXECUTE ON [dbo].[map_GetOptionsLevelsTextForEmployer] TO eeMapper
GO
