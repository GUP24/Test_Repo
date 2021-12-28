  
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_br_ReplaceField]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_br_ReplaceField]
GO


CREATE procedure [dbo].[sp_br_ReplaceField] (@intEmployersId int,  
           @intJobsId int,  
           @varTableName varchar(255),  
           @varFieldName varchar(255),  
           @varFindStr varchar(255),  
           @varReplaceStr varchar(255),
           @intPrintSQLOnly int = 0)  
        
/******************************************************************  
Purpose :   UPDATE's the field to the length of data specified if it is longer than that length  
  
Inputs  :    EmployersID  
  JobID  
  The Table to be affected  
  The Field that will be Changed  
  
History	:	Richard W Collins		03/21/2005		Modified
			Added optional paramter to display SQL and not execute
			

      
Returns :    None  
*******************************************************************/  
  
AS  
  
  
DECLARE @varSQL  varchar(2000)  
  
SET NOCOUNT ON  
  
IF @varReplaceStr IS NULL  
 SET @varReplaceStr = ''  
   
  
SET @varSQL = 'UPDATE [' + @varTableName + ']' +  
  ' SET [' + @varFieldName + '] = REPLACE([' + @varFieldName + '],''' + @varFindStr + ''',''' + @varReplaceStr + ''') ' +   
  ' WHERE mapEmployersID = ' + CAST(@intEmployersID as varchar) +   
   ' AND mapJobsID = ' + CAST(@intJobsID as varchar) +  
   ' AND [' + @varFieldName + '] IS NOT NULL'  
     

IF(@intPrintSQLOnly = 1)
	PRINT (@varSQL)
ELSE
	EXEC(@varSQL)  
  
  
