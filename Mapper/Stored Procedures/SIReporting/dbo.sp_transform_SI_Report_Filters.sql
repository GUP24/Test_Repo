CREATE PROCEDURE stage.sp_transform_SI_Report_Filters
(
	@varFilters varchar(max),
	@varFiltersOut varchar(max) = NULL output
)

AS

/*************************************************************************
Purpose :	Transforms any dashes in the input filter to the appropriate
			comma separated filters.  This sp is only for Division and 
			PayGroup filters
Inputs	:	varFilters - filterlist
Returns	:	
Created	:	03/02/2013
History	:	

*************************************************************************/
SET NOCOUNT ON

DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)

DECLARE @tmp1 TABLE (filter VARCHAR(10)) 
DECLARE @tmp2 TABLE (id INT IDENTITY(1, 1),filter VARCHAR(10))

BEGIN TRY

IF (@varFilters LIKE '%-%')
BEGIN
	/*************************************************************************
	 Get Normal Filters
	*************************************************************************/
	INSERT INTO @tmp1 
	SELECT * 
	FROM Split(@varFilters, ',') 
	WHERE items NOT LIKE '%-%' 

	/*************************************************************************
	 Get Filters With Dashes
	*************************************************************************/
	INSERT INTO @tmp2 (filter) 
	SELECT * 
	FROM Split(@varFilters, ',') 
	WHERE items LIKE '%-%' 

	/*************************************************************************
	 Breakout Filters With Dashes Into a Set of Filters
	*************************************************************************/
	WHILE( (SELECT Count(*) FROM @tmp2) > 0 ) 
	BEGIN 
		DECLARE @start INT 
		DECLARE @end INT 
		DECLARE @intlength INT 

		SELECT TOP 1 
			@start		= LEFT(filter, Charindex('-', filter, 1) - 1),
			@end		= CONVERT(INT, RIGHT(filter, Len(filter) - Charindex('-', filter, 1))),
			@intlength	= Len(LEFT(filter, Charindex('-', filter, 1) - 1 )) 
		FROM   @tmp2 
		ORDER  BY id 

		IF( @start > @end ) 
		BEGIN 
			DECLARE @inttmp INT = @start
			SET @start = @end 
			SET @end = @inttmp 
		END 

		WHILE( @start <= @end ) 
		BEGIN 
			INSERT INTO @tmp1 
			SELECT RIGHT(Replicate('0', @intlength) + CONVERT(VARCHAR, @start), @intlength) 

			SET @start = @start + 1 
		END 

		DELETE FROM @tmp2 
		WHERE  id = (SELECT Min(id) FROM @tmp2) 
	END 

	/*************************************************************************
	 Get All Filters
	*************************************************************************/
	SELECT @varFiltersOut =
	STUFF(( SELECT DISTINCT ',' + filter
			FROM @tmp1 
			ORDER BY 1 
			FOR XML PATH('')), 1, 1, '')
END
ELSE
BEGIN
	SET @varFiltersOut = @varFilters
END

END TRY
BEGIN CATCH

	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)
	
	-- Store the Error Message in the var
	SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)
	
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	RAISERROR(@varMessage, 16, 1)

END CATCH;

go
dba.stagetodbo
go
