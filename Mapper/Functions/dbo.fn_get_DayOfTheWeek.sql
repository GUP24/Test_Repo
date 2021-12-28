

CREATE FUNCTION Stage.fn_get_DayOfTheWeek
(
	-- Add the parameters for the function here
	@intSQLDOTW int,  -- SQL Server Value for Day of the Week 1 = SUN thru 7 = SAT
	@intPiviot int	  -- Day of the week from SQL to use as starting date from a numeric order
)
RETURNS int 

AS
BEGIN

	DECLARE @intDOTW as int
	--USE PIVIOT TO CONVERT FIRST DOTW FROM SUN TO DAY PASSED IN
	-- FOR EXAMPLE IF WE WANT TO USE FRIDAY AS THE START DOTW = 1
	-- THEN PASS IN 6 for @intPiviot
	
	IF(@intSQLDOTW >= @intPiviot)
	BEGIN
		SET @intDOTW = @intSQLDOTW - @intPiviot + 1
	END
	ELSE
	BEGIN
		SET @intDOTW = 8 - @intPiviot + @intSQLDOTW 
	END
	
	
	RETURN (@intDOTW)
END


GO

EXEC dba.UDFStageToDbo

GO
