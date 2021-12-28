CREATE PROCEDURE stage.sp_mapGetDBRegValue(	@intEmployersID as int,
					@intJobsID as int,
					@varKeyValue as varchar(255),
					@varValue as varchar(255) OUTPUT)
AS

/******************************************************************
Purpose :   This Proc will Get the Value from the mapper 
		Registry Tables (mapEmployersRegistry, and mapJobsRegistry)
		
		It will query the Jobs table first, and then the Employers Table.  
		--The Jobs table will override the Employers Table.
		If the result from the Jobs Table is not null, then it will
		not continue to the Employers Table
		

Inputs  :   	EmployersID
		JobID
		varKeyValue - This is the Key that will be used to search the 2 tables with
		varValue - this is an output var that will be used to return the result
		
Returns :   	None

Authors	:	Christopher Richards		11/19/2001

History:	
		
*******************************************************************/

--Clear the Value of the OUTPUT Var
SET @varValue = NULL

SELECT	@varValue = Value
FROM 	mapJobsRegistry
WHERE 	mapJobsID = @intJobsID
and 	KeyValue = @varKeyValue
	

IF @varValue IS NULL 
	BEGIN
	
	SELECT	@varValue = Value
	FROM 	mapEmployersRegistry
	WHERE 	mapEmployersID = @intEmployersID
	and 	KeyValue = @varKeyValue
	
	END


go
dba.stagetodbo
go
