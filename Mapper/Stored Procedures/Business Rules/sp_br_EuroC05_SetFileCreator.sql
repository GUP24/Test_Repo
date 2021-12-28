CREATE PROCEDURE [STAGE].sp_br_EuroC05_SetFileCreator
						(
						@intJobsID		 int,
						@intMonthOverride int = 0,
						@intPrintSQLOnly int = 0
						)
 
 AS    
      
/******************************************************************      
Purpose : 	This Proc will set yp the EuroC05 file creator SQL based on the month of the 
			year.  This logic is needed to support running full files quarterly and change files monthly
      
Inputs  :   @intJobsID - mapJobsID
			@intMonthOverride - Set to 0 to use current month, otherwise specify month here
			@intPrintSQLOnly - Set to 0 for execution, otherwise prints SQL      
        
Returns :   None      
      
Authors :   Richard W Collins		03/22/2005		Modified
      
History	:   Richard W Collins		03/22/2005		Modified
    
Notes:        
      
Sample:      
      
exec  sp_br_EuroC05_SetFileCreator,1
      
     
*******************************************************************/      

DECLARE @sql as varchar(1000)    

DECLARE @intMonth as int      
DECLARE @intError  int      
DECLARE @varMessage  varchar(255)      
DECLARE @varSPName  varchar(50)     
    
/*

DECLARE @intJobsID int
DECLARE @intPrintSQLOnly int
DECLARE @intMonthOverride int

SET @intJobsID = 423
SET	@intMonthOverride = 0
SET @intPrintSQLOnly = 1

*/

IF (@intMonthOverride = 0)
	BEGIN
		Select @intMonth = month(getdate())
	END
ELSE
	BEGIN
		SET @intMonth = @intMonthOverride
	END	

IF(@intMonth = 3 or @intMonth = 6 Or @intMonth = 9 or @intMonth = 12)
	BEGIN
		SET @sql = 'update mapfilecreator    
 					set sqlstatement = ''SELECT 	*
										 FROM 	DataOutEuroC05HyattLegal
										 WHERE 	[mapJobsID] = @intJobsID
										 AND 	[ErrorFlag] IS NULL
										''    
 					FROM mapfilecreator where mapjobsid = ' + Cast(@intJobsID as Varchar) + ' and ProcessOrder = 1'    
	END
ELSE
	BEGIN
		SET @sql = 'update mapfilecreator    
 					set sqlstatement = ''SELECT 	*
										 FROM 	DataOutEuroC05HyattLegal
										 WHERE 	[mapJobsID] = @intJobsID
										 AND 	[ErrorFlag] IS NULL
										 AND 	[ActionFlag] IS NOT NULL
										''        
 					FROM mapfilecreator where mapjobsid = ' + Cast(@intJobsID as Varchar) + ' and ProcessOrder = 1'    
	END
	
IF (@intPrintSQLOnly = 0) 
	EXEC (@sql)      
ELSE
	PRINT (@sql)      
    
    
     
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
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')      
 RAISERROR(@varMessage, 16, 1)      
      
 RETURN   

go
dba.stagetodbo
go
