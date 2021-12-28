if exists (select * from sysobjects where id = object_id(N'[dbo].[map_GetProductsForEmployer]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[map_GetProductsForEmployer]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO



CREATE procedure dbo.map_GetProductsForEmployer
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

	SELECT 	* 
	INTO	#tmpCurProducts
	FROM 	Products 
	WHERE 	EmployersID = @intEmployersID 
	AND		ISNUMERIC(EmployerKey) = 1
	AND		EmployerKey IS NOT NULL
	ORDER BY 
			CAST(EmployerKey as int)
			
			
	INSERT INTO
			#tmpCurProducts
	SELECT	*
	FROM	Products
	WHERE 	EmployersID = @intEmployersID 
	AND		(
				ISNUMERIC(EmployerKey) = 0
			OR	EmployerKey IS NULL
			)
	ORDER BY 
			EmployerKey

	SELECT	*
	FROM	#tmpCurProducts
	WHERE	eeProductTypeID != 8
	AND		(
				ProductTerminationDate IS NULL
			OR	ProductTerminationDate > GetDate()
			)
	
	DROP TABLE #tmpCurProducts

	END
ELSE
	BEGIN
	
	SELECT 	* 
	INTO	#tmpNYProducts
	FROM 	NextYearProducts 
	WHERE 	EmployersID = @intEmployersID 
	AND		ISNUMERIC(EmployerKey) = 1
	AND		EmployerKey IS NOT NULL
	ORDER BY 
			CAST(EmployerKey as int)
			
			
	INSERT INTO
			#tmpNYProducts
	SELECT	*
	FROM	NextYearProducts
	WHERE 	EmployersID = @intEmployersID 
	AND		(
				ISNUMERIC(EmployerKey) = 0
			OR	EmployerKey IS NULL
			)
	ORDER BY 
			EmployerKey

	SELECT	*
	FROM	#tmpNYProducts
	WHERE	eeProductTypeID != 8
	AND		(
				ProductTerminationDate IS NULL
			OR	ProductTerminationDate > GetDate()
			)

	DROP TABLE #tmpNYProducts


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
GRANT EXECUTE ON [dbo].[map_GetProductsForEmployer] TO eeMapper
GO
