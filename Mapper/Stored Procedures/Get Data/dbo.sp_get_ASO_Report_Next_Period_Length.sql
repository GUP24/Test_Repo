CREATE PROCEDURE stage.sp_get_ASO_Report_Next_Period_Length
       (
		@intJobID int,        
		@intClientID int		
       )  
  
AS  

--SET FMTONLY OFF;
--SET NOCOUNT ON;
  
/******************************************************************  
Purpose :	This Proc will update the PeriodLength job registry key
			for the next consecutive run

Inputs  :   			  
    
Returns :   None  
  
Authors :	Jeremy Gannaway		08/22/2011  
  
History:    Jeremy Gannaway		12/08/2011
			-Updated logic to update monthly and quarterly period 
			 lengths	
			
			Jeremy Gannaway		12/09/2011
			-Updated logic to update bimonthly, weekly, and biweekly
			 period lengths.
			 
			Jeremy Gannaway		01/24/2012		QC #151778
			-Updated logic to update frequencytype 17 (Monthly -
			 Last Day Of Month Minus 11)			
			 
			Jeremy Gannaway		02/16/2012		
			-Update logic for bimonthly to check if the end date is
			 the last day of the month
			 
			Jeremy Gannaway		03/22/2012		QC #142498
			-Updated logic for frequencytype 19 (Monthly - Last Day Of
			Month Minus 8)
			 
			Jeremy Gannaway		03/30/2012		QC #158338
			-Updated logic for frequencytype 20 (Bi-Monthly Minus 3)
	
Notes:  

DECLARE @intJobID			int
DECLARE @intClientID		int

EXEC sp_get_ASO_Report_Next_Period_Length @intJobID, @intClientID
  
*******************************************************************/  
  
DECLARE @intError			int  
DECLARE @varMessage			varchar(2000)  
DECLARE @varSPName			varchar(100)  
DECLARE @varLogMsg			varchar(255)

DECLARE	@intJobRunLogID		int
DECLARE	@vcRegValue			varchar(255)

DECLARE @ClientName			varchar(255)
DECLARE @Policy				varchar(25)
DECLARE @BeginDate			datetime
DECLARE @EndDate			datetime
DECLARE @intPeriodFrequency	int

SET @varSPName = 'sp_get_ASO_Report_Next_Period_Length'

/******************************************************************
  Get JobRunLogID
*******************************************************************/
SET @varLogMsg = 'Get JobRunLogID'   

EXEC	sp_mapGetDBRegValue @intClientID, 
							@intJobID, 
							'CurrentJobRunLogID',
							@vcRegValue OUTPUT
							
SET		@intJobRunLogID	= @vcRegValue
SET		@vcRegValue = NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END 
 
/******************************************************************
  Get PeriodFrequency
*******************************************************************/
SET @varLogMsg = 'Get PeriodFrequency'   

EXEC	sp_mapGetDBRegValue @intClientID, 
							@intJobID, 
							'PeriodFrequency',
							@vcRegValue OUTPUT

IF(@vcRegValue IS NULL OR ISNUMERIC(@vcRegValue) = 0)
	SET @intPeriodFrequency = -1
ELSE							
	SET	@intPeriodFrequency	= CONVERT(int, @vcRegValue)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END

/******************************************************************  
  Get Report Parameters  
*******************************************************************/   
SET @varLogMsg = 'Get Report Parameters'   
  
EXEC sp_get_ASO_Report_Parameters	@intJobID,
									@intClientID,   
									@ClientName output,
									@Policy output,
									@BeginDate output,
									@EndDate output

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END  

/******************************************************************  
  Update PeriodLength
*******************************************************************/   
SET @varLogMsg = 'Update PeriodLength'  

DECLARE @lastDayOfMonth DATETIME
DECLARE @lastDayNextMonth DATETIME
DECLARE @NextEndDate DATETIME

IF (@intPeriodFrequency = 3) --Weekly
BEGIN
	UPDATE Reg
	SET Value = '7',
		DataChangeDate = GetDate(),
		AuditLogonID = 'sp_get_ASO_Report_Next_Period_Length'
	FROM mapJobsRegistry Reg
	WHERE mapJobsID = @intJobID
		AND KeyValue = 'PeriodLength'
END
IF (@intPeriodFrequency = 4) --BiWeekly
BEGIN
	UPDATE Reg
	SET Value = '14',
		DataChangeDate = GetDate(),
		AuditLogonID = 'sp_get_ASO_Report_Next_Period_Length'
	FROM mapJobsRegistry Reg
	WHERE mapJobsID = @intJobID
		AND KeyValue = 'PeriodLength'
END
IF (@intPeriodFrequency = 5) --Monthly
BEGIN
	UPDATE Reg
	SET Value = CONVERT(varchar,
					DATEDIFF(dd, 
						DATEADD(MONTH, DATEDIFF(MONTH, 0, @EndDate),0), 
						DATEADD(MONTH, DATEDIFF(MONTH, 0, @EndDate) + 1,0) 
					)
				),
		DataChangeDate = GetDate(),
		AuditLogonID = 'sp_get_ASO_Report_Next_Period_Length'
	FROM mapJobsRegistry Reg
	WHERE mapJobsID = @intJobID
		AND KeyValue = 'PeriodLength'
END
ELSE IF (@intPeriodFrequency = 6 OR @intPeriodFrequency = 15) --BiMonthly
BEGIN		
	SET @lastDayOfMonth = DATEADD(dd, -1, DATEADD(mm, DATEDIFF(m, 0, @EndDate) + 1, 0))

	IF ((DatePart(dd, @EndDate) >= 15) AND (DATEDIFF(dd, @lastDayOfMonth, @EndDate) <> 0))
		UPDATE Reg
		SET Value = DATEDIFF(dd, @EndDate, DATEADD(ms, -3, DATEADD(mm, DATEDIFF(mm, 0, @EndDate) + 1, 0))),
			DataChangeDate = GetDate(),
			AuditLogonID = 'sp_get_ASO_Report_Next_Period_Length'
		FROM mapJobsRegistry Reg
		WHERE mapJobsID = @intJobID
			AND KeyValue = 'PeriodLength'
	ELSE
	BEGIN
		UPDATE Reg
		SET Value = 15,
			DataChangeDate = GetDate(),
			AuditLogonID = 'sp_get_ASO_Report_Next_Period_Length'
		FROM mapJobsRegistry Reg
		WHERE mapJobsID = @intJobID
			AND KeyValue = 'PeriodLength'
	END
END
ELSE IF (@intPeriodFrequency = 20) --BiMonthly Minus 3
BEGIN		
	SET @lastDayOfMonth = DATEADD(dd, -1, DATEADD(mm, DATEDIFF(m, 0, @EndDate) + 1, 0))
	
	SET @NextEndDate = 
		CASE 
			WHEN DATEPART(DD, @EndDate) BETWEEN 1 AND 10 
				THEN CONVERT(VARCHAR, DATEPART(MM, @EndDate)) + '/11/' + CONVERT(VARCHAR, DATEPART(YY, @EndDate))
			WHEN DATEPART(DD, @EndDate) BETWEEN 11 AND DATEPART(DD, DATEADD(DD, -5, @lastDayOfMonth)) 
				THEN DATEADD(DD, -4, @lastDayOfMonth)
			ELSE 
				CONVERT(VARCHAR, DATEPART(MM, DATEADD(MM, 1, @EndDate))) + '/11/' + CONVERT(VARCHAR, DATEPART(YY, DATEADD(MM, 1, @EndDate)))
		END	
	
	UPDATE Reg
	SET Value = DATEDIFF(DD, @EndDate, @NextEndDate),
		DataChangeDate = GetDate(),
		AuditLogonID = 'sp_get_ASO_Report_Next_Period_Length'
	FROM mapJobsRegistry Reg
	WHERE mapJobsID = @intJobID
		AND KeyValue = 'PeriodLength'
END
ELSE IF (@intPeriodFrequency = 7) --Quarterly
BEGIN
	UPDATE Reg
	SET Value = CONVERT(varchar,
					DATEDIFF(dd, 
						DATEADD(QUARTER, DATEDIFF(QUARTER, 0, @EndDate),0), 
						DATEADD(QUARTER, DATEDIFF(QUARTER, 0, @EndDate) + 1,0) 
					)
				),
		DataChangeDate = GetDate(),
		AuditLogonID = 'sp_get_ASO_Report_Next_Period_Length'			
	FROM mapJobsRegistry Reg
	WHERE mapJobsID = @intJobID
		AND KeyValue = 'PeriodLength'
END
ELSE IF (@intPeriodFrequency = 17 OR @intPeriodFrequency = 19) --Monthly - Last Day Of Month Minus 11 or 8
BEGIN	
	SET @lastDayNextMonth = DATEADD(dd, -1, DATEADD(mm, DATEDIFF(m, 0, @EndDate) + 2, 0))
	
	UPDATE Reg
	SET Value = CONVERT(varchar, DATEPART(dd, @lastDayNextMonth)),
		DataChangeDate = GetDate(),
		AuditLogonID = 'sp_get_ASO_Report_Next_Period_Length'			
	FROM mapJobsRegistry Reg
	WHERE mapJobsID = @intJobID
		AND KeyValue = 'PeriodLength'
END

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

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
			WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'
			ELSE 'General Error at ' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
