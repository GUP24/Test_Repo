  
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_br_Euro_EmployerIDValue]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_br_Euro_EmployerIDValue]
GO


CREATE procedure [STAGE].[sp_br_Euro_EmployerIDValue] 
		(
           @intJobsID int,  
           @varTableName varchar(255),  
           @varFieldName varchar(255),  
           @intPrintSQLOnly int = 0
         )  
        

/******************************************************************
Purpose :	This Proc will run Conversions for the EmployerID field 
			for all OrgField5 values for a given field name
			

Inputs  :   JobID -- JobsID
			TableName  -- DataOut Table name
			FieldName  -- Field Name in DO table containing OrgField5 to convert
			PrintSQLOnly - 0 execute, 1 print only
		
Returns :   None

Authors	:	Richard W Collins		07/05/2007	TD#2277 (BAEDI) and ITG #52315

			Gopala					12/12/2008	TD#3303	(BAEDI)
									Updated SP to use EmployerIDValue (new column in the table carEuroBRIFSA)

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= xx
SET		@intJobsID 			= xxx
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_br_Euro_EmployerIDValue]	@intEmployersID, 
											@intJobsID,
											@intLogLoadID,
											@intTestMode,
											@intAuditMode,
											@intTrackChanges
*******************************************************************/ 
  
AS  
  
  
DECLARE @varSQL  varchar(2000)  
  
SET NOCOUNT ON  
   
  
SET @varSQL = 'UPDATE DO ' + 
  ' SET [' + @varFieldName + '] = c.[EmployerIDValue] ' +
  ' FROM [' + @varTableName + '] DO Inner JOIN  carEuroBRIFSA c ON c.[OrgField5] = DO.[' + @varFieldName + '] ' + 
  ' WHERE mapJobsID = ' + CAST(@intJobsID as varchar) +  
   ' AND DO.[' + @varFieldName + '] IS NOT NULL'  
     

IF(@intPrintSQLOnly = 1)
	PRINT (@varSQL)
ELSE
	EXEC(@varSQL)  
  
  
--EXEC DBA.StageToDBO
