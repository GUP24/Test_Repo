


CREATE procedure [dbo].[sp_br_RemovePunctuation] (
		@intEmployersId int,  
		@intJobsId int,  
		@varTableName varchar(255),  
		@varFieldName varchar(255),
		@intPrintSQLOnly int = 0
		)  
        
/******************************************************************  
Purpose :   Removes the following punctuation:
				~ ! @ # $ % ^ & * - : ; ' , . ?
				
				
Inputs  :   EmployersID  
			JobID  
			Table to be affected  
			Field that will be changed  
  
History	:	Bobby Viall			11/08/2007
			

      
Returns :    None  
*******************************************************************/  
  
AS  
  
  
DECLARE @varSQL  varchar(2000)  
  
SET NOCOUNT ON   

-- Ampersand
SET @varSQL = 
	'UPDATE [' + @varTableName + ']' +  
	' SET [' + @varFieldName + '] = REPLACE([' + @varFieldName + '], ''&'', '''')' +   
	' WHERE mapEmployersID = ' + CAST(@intEmployersID as varchar) +   
		' AND mapJobsID = ' + CAST(@intJobsID as varchar) +  
		' AND [' + @varFieldName + '] IS NOT NULL'     

IF(@intPrintSQLOnly = 1)
	PRINT (@varSQL)
ELSE
	EXEC(@varSQL)
	

-- Apostrophes
SET @varSQL = 
	'UPDATE [' + @varTableName + ']' +  
	' SET [' + @varFieldName + '] = REPLACE([' + @varFieldName + '], '''''''', '''')' +   
	' WHERE mapEmployersID = ' + CAST(@intEmployersID as varchar) +   
		' AND mapJobsID = ' + CAST(@intJobsID as varchar) +  
		' AND [' + @varFieldName + '] IS NOT NULL'     

IF(@intPrintSQLOnly = 1)
	PRINT (@varSQL)
ELSE
	EXEC(@varSQL) 
	

-- Asterisk
SET @varSQL = 
	'UPDATE [' + @varTableName + ']' +  
	' SET [' + @varFieldName + '] = REPLACE([' + @varFieldName + '], ''*'', '''')' +   
	' WHERE mapEmployersID = ' + CAST(@intEmployersID as varchar) +   
		' AND mapJobsID = ' + CAST(@intJobsID as varchar) +  
		' AND [' + @varFieldName + '] IS NOT NULL'     

IF(@intPrintSQLOnly = 1)
	PRINT (@varSQL)
ELSE
	EXEC(@varSQL)
	

-- At Sign
SET @varSQL = 
	'UPDATE [' + @varTableName + ']' +  
	' SET [' + @varFieldName + '] = REPLACE([' + @varFieldName + '], ''@'', '''')' +   
	' WHERE mapEmployersID = ' + CAST(@intEmployersID as varchar) +   
		' AND mapJobsID = ' + CAST(@intJobsID as varchar) +  
		' AND [' + @varFieldName + '] IS NOT NULL'     

IF(@intPrintSQLOnly = 1)
	PRINT (@varSQL)
ELSE
	EXEC(@varSQL)
	

-- Carat
SET @varSQL = 
	'UPDATE [' + @varTableName + ']' +  
	' SET [' + @varFieldName + '] = REPLACE([' + @varFieldName + '], ''^'', '''')' +   
	' WHERE mapEmployersID = ' + CAST(@intEmployersID as varchar) +   
		' AND mapJobsID = ' + CAST(@intJobsID as varchar) +  
		' AND [' + @varFieldName + '] IS NOT NULL'     

IF(@intPrintSQLOnly = 1)
	PRINT (@varSQL)
ELSE
	EXEC(@varSQL) 
	

-- Colon
SET @varSQL = 
	'UPDATE [' + @varTableName + ']' +  
	' SET [' + @varFieldName + '] = REPLACE([' + @varFieldName + '], '':'', '''')' +   
	' WHERE mapEmployersID = ' + CAST(@intEmployersID as varchar) +   
		' AND mapJobsID = ' + CAST(@intJobsID as varchar) +  
		' AND [' + @varFieldName + '] IS NOT NULL'     

IF(@intPrintSQLOnly = 1)
	PRINT (@varSQL)
ELSE
	EXEC(@varSQL)
	

-- Commas
SET @varSQL = 
	'UPDATE [' + @varTableName + ']' +  
	' SET [' + @varFieldName + '] = REPLACE([' + @varFieldName + '], '','', '''')' +   
	' WHERE mapEmployersID = ' + CAST(@intEmployersID as varchar) +   
		' AND mapJobsID = ' + CAST(@intJobsID as varchar) +  
		' AND [' + @varFieldName + '] IS NOT NULL'     

IF(@intPrintSQLOnly = 1)
	PRINT (@varSQL)
ELSE
	EXEC(@varSQL)
	

-- Dollar Sign
SET @varSQL = 
	'UPDATE [' + @varTableName + ']' +  
	' SET [' + @varFieldName + '] = REPLACE([' + @varFieldName + '], ''$'', '''')' +   
	' WHERE mapEmployersID = ' + CAST(@intEmployersID as varchar) +   
		' AND mapJobsID = ' + CAST(@intJobsID as varchar) +  
		' AND [' + @varFieldName + '] IS NOT NULL'     

IF(@intPrintSQLOnly = 1)
	PRINT (@varSQL)
ELSE
	EXEC(@varSQL)
	

-- Exclamation Point
SET @varSQL = 
	'UPDATE [' + @varTableName + ']' +  
	' SET [' + @varFieldName + '] = REPLACE([' + @varFieldName + '], ''!'', '''')' +   
	' WHERE mapEmployersID = ' + CAST(@intEmployersID as varchar) +   
		' AND mapJobsID = ' + CAST(@intJobsID as varchar) +  
		' AND [' + @varFieldName + '] IS NOT NULL'     

IF(@intPrintSQLOnly = 1)
	PRINT (@varSQL)
ELSE
	EXEC(@varSQL)
	
	
-- Hyphens
SET @varSQL = 
	'UPDATE [' + @varTableName + ']' +  
	' SET [' + @varFieldName + '] = REPLACE([' + @varFieldName + '], ''-'', '''')' +   
	' WHERE mapEmployersID = ' + CAST(@intEmployersID as varchar) +   
		' AND mapJobsID = ' + CAST(@intJobsID as varchar) +  
		' AND [' + @varFieldName + '] IS NOT NULL'     

IF(@intPrintSQLOnly = 1)
	PRINT (@varSQL)
ELSE
	EXEC(@varSQL)   

-- Number Signs
SET @varSQL = 
	'UPDATE [' + @varTableName + ']' +  
	' SET [' + @varFieldName + '] = REPLACE([' + @varFieldName + '], ''#'', '''')' +   
	' WHERE mapEmployersID = ' + CAST(@intEmployersID as varchar) +   
		' AND mapJobsID = ' + CAST(@intJobsID as varchar) +  
		' AND [' + @varFieldName + '] IS NOT NULL'     

IF(@intPrintSQLOnly = 1)
	PRINT (@varSQL)
ELSE
	EXEC(@varSQL)   
   

-- Percent Sign
SET @varSQL = 
	'UPDATE [' + @varTableName + ']' +  
	' SET [' + @varFieldName + '] = REPLACE([' + @varFieldName + '], ''%'', '''')' +   
	' WHERE mapEmployersID = ' + CAST(@intEmployersID as varchar) +   
		' AND mapJobsID = ' + CAST(@intJobsID as varchar) +  
		' AND [' + @varFieldName + '] IS NOT NULL'     

IF(@intPrintSQLOnly = 1)
	PRINT (@varSQL)
ELSE
	EXEC(@varSQL)   
	

-- Periods
SET @varSQL = 
	'UPDATE [' + @varTableName + ']' +  
	' SET [' + @varFieldName + '] = REPLACE([' + @varFieldName + '], ''.'', '''')' +   
	' WHERE mapEmployersID = ' + CAST(@intEmployersID as varchar) +   
		' AND mapJobsID = ' + CAST(@intJobsID as varchar) +  
		' AND [' + @varFieldName + '] IS NOT NULL'     

IF(@intPrintSQLOnly = 1)
	PRINT (@varSQL)
ELSE
	EXEC(@varSQL)   
	

-- Question Mark
SET @varSQL = 
	'UPDATE [' + @varTableName + ']' +  
	' SET [' + @varFieldName + '] = REPLACE([' + @varFieldName + '], ''?'', '''')' +   
	' WHERE mapEmployersID = ' + CAST(@intEmployersID as varchar) +   
		' AND mapJobsID = ' + CAST(@intJobsID as varchar) +  
		' AND [' + @varFieldName + '] IS NOT NULL'     

IF(@intPrintSQLOnly = 1)
	PRINT (@varSQL)
ELSE
	EXEC(@varSQL) 
	
	
-- Semicolon
SET @varSQL = 
	'UPDATE [' + @varTableName + ']' +  
	' SET [' + @varFieldName + '] = REPLACE([' + @varFieldName + '], '';'', '''')' +   
	' WHERE mapEmployersID = ' + CAST(@intEmployersID as varchar) +   
		' AND mapJobsID = ' + CAST(@intJobsID as varchar) +  
		' AND [' + @varFieldName + '] IS NOT NULL'     

IF(@intPrintSQLOnly = 1)
	PRINT (@varSQL)
ELSE
	EXEC(@varSQL)   
	

-- Tilde
SET @varSQL = 
	'UPDATE [' + @varTableName + ']' +  
	' SET [' + @varFieldName + '] = REPLACE([' + @varFieldName + '], ''~'', '''')' +   
	' WHERE mapEmployersID = ' + CAST(@intEmployersID as varchar) +   
		' AND mapJobsID = ' + CAST(@intJobsID as varchar) +  
		' AND [' + @varFieldName + '] IS NOT NULL'     

IF(@intPrintSQLOnly = 1)
	PRINT (@varSQL)
ELSE
	EXEC(@varSQL)
  


go
dba.stagetodbo
go
