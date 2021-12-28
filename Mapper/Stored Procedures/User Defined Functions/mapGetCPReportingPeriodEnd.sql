--drop FUNCTION [dbo].[mapGetBusinessDate] 
--drop FUNCTION [stage].[mapGetBusinessDate] 
--EXEC	dba.UDFStageToDBO 

CREATE FUNCTION [STAGE].[mapGetCPReportingPeriodEnd] (@intClientID int,@intJobID int)  

/******************************************************************
Purpose :   This Proc will return the Reporting Period End Date based on the job Id provided. 
			

Inputs  :  
		
Returns :   @ReportingDateEnd	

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
	DECLARE @ReportingDateEnd   DATETIME
	DECLARE @intPayFrequency INT


SELECT @vcRegValue = Value  FROM  mapJobsRegistry  WHERE  mapJobsID = @intJobID  and  KeyValue = 'CPPaymentsFrequency'


         
IF (ISNUMERIC(@vcRegValue) = 1)  
BEGIN  
 SET @intPayFrequency = CONVERT(int, @vcRegValue)  
   
 IF (@intPayFrequency = 5) --Monthly  
 BEGIN  
  SET @ReportingDateEnd = DATEADD(MONTH, DATEDIFF(MONTH, 0, CURRENT_TIMESTAMP),0)  
  SET @ReportingDateEnd = DATEADD(ms, -2, @ReportingDateEnd) 
  
 END  
 ELSE IF (@intPayFrequency = 7) --Quarterly  
 BEGIN  
  SET @ReportingDateEnd = DATEADD(QUARTER, DATEDIFF(QUARTER, 0, CURRENT_TIMESTAMP),0)  
  SET @ReportingDateEnd = DATEADD(ms, -2, @ReportingDateEnd)  
 END

ELSE IF (@intPayFrequency = 10) --2 monthsago
 BEGIN  
  SET @ReportingDateEnd = DATEADD(MONTH, DATEDIFF(MONTH, 0, CURRENT_TIMESTAMP),0)
  SET @ReportingDateEnd = DATEADD(MONTH, -1, @ReportingDateEnd)   
  SET @ReportingDateEnd = DATEADD(ms, -2, @ReportingDateEnd) 
 END

END
ELSE
SET @ReportingDateEnd=GetDate()


RETURN @ReportingDateEnd
END

go
dba.stagetodbo
go
