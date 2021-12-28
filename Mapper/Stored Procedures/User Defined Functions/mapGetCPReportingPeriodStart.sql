--drop FUNCTION [dbo].[mapGetBusinessDate] 
--drop FUNCTION [stage].[mapGetBusinessDate] 
--EXEC	dba.UDFStageToDBO 

CREATE FUNCTION [STAGE].[mapGetCPReportingPeriodStart] (@intClientID int,@intJobID int)  

/******************************************************************
Purpose :   This Proc will return the Reporting Period Start Date based on the job Id provided. 
			

Inputs  :  
		
Returns :   @ReportingDateStart		

Authors	:	G Finn				02/23/2011

History:	

Notes:		
*******************************************************************/

RETURNS DATETIME

BEGIN 
	/*

	DECLARE @intJobID			int
	SET 	@intJobID= 1487
	*/
	
 
	DECLARE @vcRegValue VARCHAR(50)
	DECLARE @ReportingDateStart   DATETIME
	DECLARE @intPayFrequency INT
	


SELECT @vcRegValue = Value  FROM  mapJobsRegistry  WHERE  mapJobsID = @intJobID  and  KeyValue = 'CPPaymentsFrequency'
         
IF (ISNUMERIC(@vcRegValue) = 1)  
BEGIN  
 SET @intPayFrequency = CONVERT(int, @vcRegValue)  
   
 IF (@intPayFrequency = 5) --Monthly  
 BEGIN  
  SET @ReportingDateStart = DATEADD(MONTH, DATEDIFF(MONTH, 0, CURRENT_TIMESTAMP) - 1,0)  
  
 END  
 ELSE IF (@intPayFrequency = 7) --Quarterly  
 BEGIN  
  SET @ReportingDateStart = DATEADD(QUARTER, DATEDIFF(QUARTER, 0, CURRENT_TIMESTAMP) - 1,0)  
 
END
ELSE IF (@intPayFrequency = 10) --2 months ago
 BEGIN  
   SET @ReportingDateStart = DATEADD(MONTH, DATEDIFF(MONTH, 0, CURRENT_TIMESTAMP) - 1,0)  
 set @ReportingDateStart = DATEADD(MONTH, -1,@ReportingDateStart)  
END

END
ELSE
SET @ReportingDateStart=GetDate()

RETURN @ReportingDateStart
END
go
dba.stagetodbo
go
