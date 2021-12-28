CREATE PROCEDURE [stage].[sp_get_NextScheduleDate]  
	(  
		  @iEmpID      as  int,  
		  @iJobID      as  int,   
		  @imapJobsFrequencyTypeID  as  int,   
		  @dtDate      as  datetime,  
		  @iTablesID     as int,  
		  @bPrintOnly     as bit = 0,  
		  @vcDate      as varchar(25) OUTPUT  
	)  
  
AS  
  
/******************************************************************  
Purpose : This Proc will return the next schedule date for a job  
  
   1 Hourly  
   2 Daily  
   3 Weekly  
   4 Bi-Weekly 14 days  
   5 Monthly  
   6 Bi-Monthly 
   7 Quarterly  
   8 Semi-Annual  
   9 Annual  
   10 Custom  
   11 Weekday  
   12 MWF  
   13 Last Day of  the  Month  
   14 MTTh  
   15 Bi-Monthly Plus 1 day
   16 Monthly - Monday after the 3rd Friday
   17 Monthly - Last Day of Month Minus 11
   18 Tuesday - Saturday
   19 Monthly - Last Day of Month Minus 9
   20 Bi-Monthly Minus 3 days
   21 Monday - Thursday, Saturday
   22 Every - 28 days
   23 Quarterly on Fourth Business Day of Month
   
Inputs  :     
   @iEmpID      Employer ID,  
   @iJobID      Job ID,   
   @imapJobsFrequencyTypeID  Frequency,   
   @dtDate      Today date,  
   @iTablesID     Table ID,  
   @bPrintOnly     Print Only,  
   @vcDate      Next schedule date  
    
Returns :   vcDate  
  
Authors : 	Thuy Bui   11/02/2006  
  
History:   	Richard W Collins	3/29/2007	TD #2187 (BAEDI) and ITG #49850
			Modified to fix type #13 - time stamp incorrect
			
			Richard W Collins	3/29/2007	TD #2187 (BAEDI) and ITG #49850
			Type #13 still bugged.  Fixed issue where end of the month scheduling
			was not working properly.
			
			Eric Vaughn			3/18/2008	TD #2784 (BAEDI) and ITG #75942
			Modified to fix type #13.  Year was not adjusted correctly when 
   			the input date was in Nov or Dec.
   			
   			Ben Knox			11/29/2011  TD #145484  
			Modified to fix type 6.  BiMonthly was running every 15 days.  Changed to run  
			on the 15th and last day of month.  
			
			Jeremy Gannaway		12/08/2011	QC #145484
			Added type 15 to support ASO semimonthly jobs
			
			Jeremy Gannaway		12/27/2011	QC #145484
			Modified to fix types 6 & 15 as the time element wasn't being reported
			correctly when choosing the last day of the month.
			
			Jeremy Gannaway		01/13/2012	QC #153138
			Added type 16 to support VB Monthly jobs
			
			Jeremy Gannaway		01/24/2012	QC #151778
			Added type 17 to support ASO reports
			
			Jeremy Gannaway		02/02/2012
			Added type 18 to support Tuesday - Saturday Schedules
			
			Jeremy Gannaway		01/24/2012	QC #142498
			Added type 19 to support ASO reports
			
			Jeremy Gannaway		03/30/2012	QC #158338
			Added type 20 to support ASO reports
			  
			Jeremy Gannaway		08/03/2013  QC #180403
			Added type 21
			
			David Cammilleri	03/04/2014  QC #182873  
			Added type 22 to support VB running every 4th week

			Sean Macklin		27/05/2018	RITM0179023
			Added type 23 to support running quarterly on the 4th business day.

Notes:    
  
Sample:  
  
DECLARE @vcDate varchar(25)  
  
exec  sp_get_NextScheduleDate 1, 1, 1, GETDATE(), 0, 0, @vcDate OUTPUT  
  
SELECT @vcDate  
*******************************************************************/  
  
DECLARE @intError  int  
DECLARE @varMessage  varchar(255)  
DECLARE @varSPName  varchar(50)  
  
DECLARE @dtTemp   datetime  
DECLARE @lastDayOfNextMonth DATETIME
/*  
DECLARE   
  @iEmpID      as  int,  
  @iJobID      as  int,   
  @imapJobsFrequencyTypeID  as  int,   
  @dtDate      as  datetime,  
  @iTablesID     as int,  
  @bPrintOnly     as bit,  
  @vcDate      as varchar(25)  
  
SELECT   
  @iEmpID      = xxx,  
  @iJobID      = xxx,   
  @imapJobsFrequencyTypeID  = 1,   
  @dtDate      = GETDATE(),  
  @iTablesID     = 0,  
  @bPrintOnly     = 1,  
  @vcDate      = ''  
*/  
  
SELECT @dtTemp =   
   CASE  
    WHEN @imapJobsFrequencyTypeID = 1  THEN DATEADD(hh, 1,  @dtDate)  
    WHEN @imapJobsFrequencyTypeID = 2  THEN DATEADD(dd, 1,  @dtDate)  
    WHEN @imapJobsFrequencyTypeID = 3  THEN DATEADD(wk, 1,  @dtDate)  
    WHEN @imapJobsFrequencyTypeID = 4  THEN DATEADD(dd, 14,  @dtDate)  
    WHEN @imapJobsFrequencyTypeID = 5  THEN DATEADD(mm, 1,  @dtDate)  
    WHEN @imapJobsFrequencyTypeID = 7  THEN DATEADD(mm, 3,  @dtDate)  
    WHEN @imapJobsFrequencyTypeID = 8  THEN DATEADD(mm, 6,  @dtDate)  
    WHEN @imapJobsFrequencyTypeID = 9  THEN DATEADD(yy, 1,  @dtDate)
    WHEN @imapJobsFrequencyTypeID = 22  THEN DATEADD(dd, 28,  @dtDate)  
    ELSE NULL  
   END  

--Bi-Monthly   
IF (@imapJobsFrequencyTypeID IN (6,15,20))
BEGIN  
	DECLARE @lastDayOfCurrentMonth datetime  
	DECLARE @15thThisMonth varchar(12)  
	DECLARE @intDayOffset int  
	
	SET @lastDayOfCurrentMonth = DATEADD(dd, -1, DATEADD(mm, DATEDIFF(m, 0, @dtDate) + 1, 0))
	SET @lastDayOfCurrentMonth =  DATEADD(HOUR, DATEPART(HOUR, @dtDate), @lastDayOfCurrentMonth)
	SET @lastDayOfCurrentMonth =  DATEADD(MINUTE, DATEPART(MINUTE, @dtDate), @lastDayOfCurrentMonth)
	SET @lastDayOfCurrentMonth =  DATEADD(SECOND, DATEPART(SECOND, @dtDate), @lastDayOfCurrentMonth)
	SET @15thThisMonth = CONVERT(varchar, DATEPART(MONTH, @dtDate)) + '/15/' + CONVERT(varchar, DATEPART(YEAR, @dtDate))  
	
	IF(
		(@imapJobsFrequencyTypeID IN (6,15) AND DATEPART(DAY, @dtDate) >= 15)
			OR
		(@imapJobsFrequencyTypeID IN (20) AND DATEPART(DAY, @dtDate) >= 12)
	)  
	BEGIN  
		IF(@imapJobsFrequencyTypeID IN (6,15) AND DATEDIFF(DAY, @dtDate, @lastDayOfCurrentMonth) = 0) 
		BEGIN  
			SET @dtTemp = DATEADD(DAY, 15, @dtDate)  
		END  
		ELSE IF (@imapJobsFrequencyTypeID IN (20) AND DATEDIFF(DAY, @dtDate, @lastDayOfCurrentMonth) BETWEEN 0 AND 3)
		BEGIN
			SET @dtTemp = DATEADD(DAY, DATEDIFF(DAY, @dtDate, @lastDayOfCurrentMonth) + 15, @dtDate)  
		END
		ELSE  
		BEGIN  
			SET @dtTemp = @lastDayOfCurrentMonth  
		END  
	END  
	ELSE  
	BEGIN  
		SET @dtTemp = DATEADD(DAY, DATEDIFF(DAY, @dtDate, @15thThisMonth), @dtDate)  
	END  
	
	IF (@imapJobsFrequencyTypeID = 15 AND @dtTemp IS NOT NULL)
		SET @dtTemp = DATEADD(DAY, 1, @dtTemp)		
	IF (@imapJobsFrequencyTypeID = 20 AND @dtTemp IS NOT NULL)
		SET @dtTemp = DATEADD(DAY, -3, @dtTemp)		
END          
  
-- Custom  
IF @imapJobsFrequencyTypeID = 10  
 BEGIN  
  IF ISNULL(@iTablesID, 0) > 0  
   BEGIN  
    IF(EXISTS(SELECT * FROM mapJobsSendDate WHERE  TablesID = @iTablesID AND  CAST([SendDate] AS datetime) > GETDATE()))   
    BEGIN
    	SELECT  TOP 1 @dtTemp = CAST( ([SendDate] + ' ' + CONVERT(varchar, @dtDate, 108)) AS datetime )  
    	FROM  mapJobsSendDate   
    	WHERE  TablesID = @iTablesID  
	    AND  CAST([SendDate] AS datetime) > GETDATE()   
	    ORDER BY   
	      CAST([SendDate] AS datetime)  
	END
	ELSE
	BEGIN
		SET @dtTemp = NULL
		RAISERROR('Missing Job Send Date from Custom Schedule', 16, 1) 
		RETURN
	END
   END  
  ELSE  
   BEGIN  
    SET @intError = 1  
  
    GOTO ERRORHANDLER  
   END  
 END  
  
  
-- Weekday  
IF @imapJobsFrequencyTypeID = 11   
 BEGIN  
  WHILE DATEPART(dw, @dtDate) > 0  
   BEGIN  
    SET @dtDate = DATEADD(dd, 1, @dtDate)  
      
    SET @dtTemp = @dtDate  
        
    IF DATEPART(dw, @dtDate) > 1 AND DATEPART(dw, @dtDate) < 7  
       BREAK  
    ELSE  
       CONTINUE  
   END  
 END  
  
  
-- MWF  
IF @imapJobsFrequencyTypeID = 12   
 BEGIN  
  WHILE DATEPART(dw, @dtDate) > 0  
   BEGIN  
    SET @dtDate = DATEADD(dd, 1, @dtDate)  
        
    SET @dtTemp = @dtDate  
        
    IF DATEPART(dw, @dtDate) IN (2, 4, 6)  
       BREAK  
    ELSE  
       CONTINUE  
   END  
 END  
  
  
-- Last Day of  the  Month  
IF @imapJobsFrequencyTypeID = 13    
 BEGIN  
  DECLARE @dtFirstDayOfNextMonthDate AS datetime  
  
  DECLARE @vcDW as varchar(255)  
  DECLARE @iDD as int
  
  SET @dtFirstDayOfNextMonthDate = CAST( MONTH( DATEADD(mm, 2, @dtDate) ) AS varchar ) + '/1/' + 
  			--TD# 2784
  			CASE CAST(MONTH(@dtDate) AS varchar)
  				WHEN '11' THEN CAST(YEAR(DATEADD(yyyy, 1, @dtDate)) AS varchar)
  				WHEN '12' THEN CAST(YEAR(DATEADD(yyyy, 1, @dtDate)) AS varchar)
  				ELSE CAST(YEAR(@dtDate) AS varchar)
			END  
			
  SET @iDD = DateDiff(d,@dtDate,@dtFirstDayOfNextMonthDate)
  
  SET @dtTemp = DATEADD(d, @iDD-1, @dtDate)  
  
 END  
  
  
-- MTTh  
IF @imapJobsFrequencyTypeID = 14   
 BEGIN  
  WHILE DATEPART(dw, @dtDate) > 0  
   BEGIN  
    SET @dtDate = DATEADD(dd, 1, @dtDate)  
        
    SET @dtTemp = @dtDate  
        
    IF DATEPART(dw, @dtDate) IN (2, 3, 5)  
       BREAK  
    ELSE  
       CONTINUE  
   END  
 END  
 
-- Monthly - Monday after the 3rd Friday
IF @imapJobsFrequencyTypeID = 16 
 BEGIN  
	DECLARE @dtNextMonth DATETIME, @intFridayCount int
	--Get first of next month
	SET @dtNextMonth =  DATEADD(MONTH, DATEDIFF(MONTH, 0, @dtDate) + 1,0)
	
	--Set @intFridayCount to 1 if the 1st of next month is a Friday
	IF(DATENAME(dw,@dtNextMonth) = 'Friday')
		SET @intFridayCount = 1
	ELSE
		SET @intFridayCount = 0
	
	--Loop through each day of next month until we find the 3rd Friday
	WHILE (@intFridayCount < 3)
	BEGIN
		SET @dtNextMonth = DATEADD(dd, 1, @dtNextMonth)
		IF(DATENAME(dw,@dtNextMonth) = 'Friday')
			SET @intFridayCount = @intFridayCount + 1	
	END
	
	--Add 3 days to get the Monday after the 3rd Friday and add time info
	SET @dtTemp = DATEADD(dd, 3, @dtNextMonth)
	SET @dtTemp =  DATEADD(HOUR, DATEPART(HOUR, @dtDate), @dtTemp)
	SET @dtTemp =  DATEADD(MINUTE, DATEPART(MINUTE, @dtDate), @dtTemp)
	SET @dtTemp =  DATEADD(SECOND, DATEPART(SECOND, @dtDate), @dtTemp)
 END  

-- Monthly - Last Day Of Month Minus 11
IF @imapJobsFrequencyTypeID = 17 
 BEGIN  	
	--Get last day of next month
	SET @lastDayOfNextMonth = DATEADD(dd, -1, DATEADD(mm, DATEDIFF(m, 0, @dtDate) + 2, 0))
	
	--Subtract 11 days and add time info
	SET @dtTemp = DATEADD(dd, -11, @lastDayOfNextMonth)
	SET @dtTemp =  DATEADD(HOUR, DATEPART(HOUR, @dtDate), @dtTemp)
	SET @dtTemp =  DATEADD(MINUTE, DATEPART(MINUTE, @dtDate), @dtTemp)
	SET @dtTemp =  DATEADD(SECOND, DATEPART(SECOND, @dtDate), @dtTemp)
 END  

-- Tuesday - Saturday
IF @imapJobsFrequencyTypeID = 18 
 BEGIN  
	SET @dtTemp = CASE 
		WHEN DATENAME(dw, @dtDate) = 'Tuesday'
			OR DATENAME(dw, @dtDate) = 'Wednesday'
			OR DATENAME(dw, @dtDate) = 'Thursday'
			OR DATENAME(dw, @dtDate) = 'Friday'
		THEN DATEADD(dd, 1, @dtDate)
		WHEN DATENAME(dw, @dtDate) = 'Saturday'
		THEN DATEADD(dd, 3, @dtDate)
	END						
 END

-- Monthly - Last Day Of Month Minus 8
IF @imapJobsFrequencyTypeID = 19 
 BEGIN  	
	--Get last day of next month
	SET @lastDayOfNextMonth = DATEADD(dd, -1, DATEADD(mm, DATEDIFF(m, 0, @dtDate) + 2, 0))
	
	--Subtract 8 days and add time info
	SET @dtTemp = DATEADD(dd, -8, @lastDayOfNextMonth)
	SET @dtTemp =  DATEADD(HOUR, DATEPART(HOUR, @dtDate), @dtTemp)
	SET @dtTemp =  DATEADD(MINUTE, DATEPART(MINUTE, @dtDate), @dtTemp)
	SET @dtTemp =  DATEADD(SECOND, DATEPART(SECOND, @dtDate), @dtTemp)
 END  

-- Mon-Thu, Sat
IF @imapJobsFrequencyTypeID = 21 
 BEGIN  
	SET @dtTemp = CASE 
		WHEN DATENAME(dw, @dtDate) = 'Monday'
			OR DATENAME(dw, @dtDate) = 'Tuesday'
			OR DATENAME(dw, @dtDate) = 'Wednesday'			
		THEN DATEADD(dd, 1, @dtDate)
		WHEN DATENAME(dw, @dtDate) = 'Thursday'
			OR DATENAME(dw, @dtDate) = 'Saturday'
		THEN DATEADD(dd, 2, @dtDate)
	END						
 END

-- Quarterly on Fourth Business Day of Month
If @imapJobsFrequencyTypeID = 23
	Begin
		Declare @QuarterFirstDay DateTime

		--Get first Day of next quarter
		Set @QuarterFirstDay = DateAdd (qq,DateDIff(qq,0,@dtDate)+1,0)

		--Find 3rd business Day
		Set @dtTemp = DateAdd (dd,Case DateName (dw,@QuarterFirstDay)
									When 'Sunday' Then 4
									When 'Monday' Then 3
									When 'Tuesday' Then 3
									When 'Wednesday' Then 5
									When 'Thursday' Then 5
									When 'Friday' Then 5
									When 'Saturday' Then 5
								End, @QuarterFirstDay)+ ' '

		Set @dtTemp = CONVERT(varchar, @dtTemp, 101) + ' ' + CONVERT(varchar, @dtDate, 108)  

	End


IF @dtTemp IS NULL  
 BEGIN  
  SET @intError = 1  
  
  GOTO ERRORHANDLER  
 END  
ELSE  
 SET @vcDate = CONVERT(varchar, @dtTemp, 101) + ' ' + CONVERT(varchar, @dtTemp, 108)  
  
  
IF @bPrintOnly = 1 PRINT @vcDate  
  
   
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  
  GOTO ERRORHANDLER  
 END  
  
  
RETURN  
  
  
ERRORHANDLER:  
 --Get the SP Name from the SysObjects Table  
 SELECT @varSPName = Name  
 FROM SysObjects  
 WHERE ID = @@PROCID  
  
 -- Store the Error Message in the var  
 SELECT @varMessage =   
  CASE @intError  
   WHEN 1 THEN 'Error There was a Problem setting Next Schedule Date!'  
  END  
  
 --This will Raise the Error with the SP Name :: Error Message Set Above  
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
 RAISERROR(@varMessage, 16, 1)  
  
 RETURN  

GO

EXEC DBA.StageToDBO

GO
