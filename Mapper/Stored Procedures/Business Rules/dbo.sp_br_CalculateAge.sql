CREATE procedure stage.sp_br_CalculateAge (@dteDateOfBirth datetime,
					@dteReferenceDate datetime,
					@intAge int OUTPUT)
						
/******************************************************************
Purpose :   Calculate the Persons Age based on a Reference Date

Inputs  :   DOB
			ReferenceDate
				
Returns :   Age
*******************************************************************/

AS

SET NOCOUNT ON


DECLARE	@intError				int

DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE	@intYear				int
DECLARE	@intMonth				int
DECLARE	@intDay					int
DECLARE	@intValidDate			int

SET @intAge = DATEDIFF(yyyy, @dteDateOfBirth, @dteReferenceDate)

SET @intYear 	= DATEPART(yyyy, @dteReferenceDate)
SET @intMonth 	= DATEPART(mm, @dteDateOfBirth)
SET @intDay 	= DATEPART(dd, @dteDateOfBirth)

SET @intValidDate = 1

IF @intMonth = 2 AND @intDay = 29
	BEGIN
		IF RIGHT(CAST(@intYear AS varchar), 1) = '0' 
			BEGIN
				IF (@intYear % 400) = 0
					SET @intValidDate = 1
			END
		ELSE
			BEGIN
				IF (@intYear % 4) = 0
					SET @intValidDate = 1
				ELSE
					SET @intValidDate = 0
			END
	END
	
IF @intValidDate = 0
	SET @intDay = @intDay - 1

IF @dteReferenceDate < CONVERT(datetime, STR(@intYear) + '/' + STR(@intMonth) + '/' + STR(@intDay), 101)
	SET @intAge = @intAge - 1
	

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
			WHEN 1 THEN CAST(@dteDateOfBirth AS varchar)
			
			ELSE 'Unknown error occured!!!!!'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
