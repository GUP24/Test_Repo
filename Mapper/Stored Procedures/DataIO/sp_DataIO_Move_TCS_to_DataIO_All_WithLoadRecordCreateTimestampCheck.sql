CREATE PROCEDURE stage.sp_DataIO_Move_TCS_to_DataIO_All_WithLoadRecordCreateTimestampCheck  
       (                                                                
        @intClientID  int,                                                                
        @intJobID    int,                                                                
        @intSystemID  int,                                                                
        @intDirectionFlag int                                                                
       )                                                                
                                                                
                                                                
AS                                                                
                                                                
                                                                
/******************************************************************                                                                
Purpose : This Proc will populate all of the DataIOTCS tables with 
	  data from BAS in the tcs* tables.
                    
          Tables:
          
          	DataIOTCSDemo
	  	DataIOTCSCoverage
	  	DataIOTCSDeduction
	  	DataIOTCSFMLA1
	  	DataIOTCSFMLA2
                                                                     
Inputs  :  mapClientID                                                                
   	   mapJobID                                                                
   	   mapSystemID                                                                
           mapDirectionFlag                                                                
                                                                  
Returns :  None                                                                
                                                                
Authors :  Larry Huse 4/12/16 - Copied from sp_DataIO_Move_TCS_to_DataIO_All.  Updated query to check
			LoadRecordCreateTimeStamp <= @JobRunDate.
           
History:   
                                                                
Notes:         

 DECLARE @intJobID   		int              
 DECLARE @intClientID  		int              
 DECLARE @intSystemID  		int              
 DECLARE @intDirectionFlag 	int
 
 SET  @intJobID   		= -1              
 SET  @intClientID  		= -1
 SET  @intSystemID   		= 7    
 SET  @intDirectionFlag 	= 0
 
 EXEC sp_DataIO_Move_TCS_to_DataIO_All @intJobID,@intClientID,@intSystemID,@intDirectionFlag
 
 SELECT COUNT(*) as DataIOTCSDemo  	FROM DataIOTCSDemo 	WHERE mapJobID = @intJobID
 SELECT COUNT(*) as DataIOTCSCoverage  	FROM DataIOTCSCoverage 	WHERE mapJobID = @intJobID
 SELECT COUNT(*) as DataIOTCSDeduction  FROM DataIOTCSDeduction WHERE mapJobID = @intJobID
 SELECT COUNT(*) as DataIOTCSFMLA1 	FROM DataIOTCSFMLA1 	WHERE mapJobID = @intJobID
 SELECT COUNT(*) as DataIOTCSFMLA2  	FROM DataIOTCSFMLA2 	WHERE mapJobID = @intJobID
                                                                
*******************************************************************/                                                                
                                                                
DECLARE @intError   int                                                                
DECLARE @varMessage   varchar(2000)                                                                
DECLARE @varSPName   varchar(100)                                                                
DECLARE @varLogMsg   varchar(255)                                                              
DECLARE @varDWGroupID  varchar(20)                                                              
DECLARE @varClientGroupID varchar(20)                                                              
                                                              
DECLARE @intJobRunLogID  int                                                                
DECLARE @vcRegValue   			varchar(255)                                                                
                                                              
                                               
DECLARE @dteCurrentDate 		varchar(10)                                                    
DECLARE @dteRunDate DATETIME
                                 
              
/*        

 DECLARE @intJobID   		int              
 DECLARE @intClientID  		int              
 DECLARE @intSystemID  		int              
 DECLARE @intDirectionFlag 	int
 
 SET  @intJobID   		= 1450              
 SET  @intClientID  		= 7001              
 SET  @intSystemID   		= 7    
 SET  @intDirectionFlag 	= 0
 
*/ 


Set @varSPName = OBJECT_NAME(@@PROCID)          
                                                    
                                    
BEGIN TRY                                                         
                                                
                                                          
/******************************************************************                                                                
  Get JobRunLogID                                                                
*******************************************************************/                                                                
SET @varLogMsg = 'Get JobRunLogID'                                                                

EXEC sp_mapGetDBRegValue @intClientID,                                                                 
       @intJobID,                                                                 
       'CurrentJobRunLogID',                                                                
       @vcRegValue OUTPUT                                                                
                                                                       
SET  @intJobRunLogID = @vcRegValue                                                                
                                                                
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                                                                 
          
/******************************************************************
  Set Run Date
*******************************************************************/
SET @varLogMsg = 'Set Run Date'

EXEC sp_mapGetDBRegValue      @intClientID,
                              @intJobID,
                             'JobRunDate',
                              @vcRegValue OUTPUT

IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)
BEGIN
      SET @dteRunDate = GetDate()
END
ELSE
BEGIN
      SET @dteRunDate = CONVERT(datetime, @vcRegValue)
END

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		  
		                        
                                
/******************************************************************                                                                
  QC #189083

  Build Temp table #t to hold EmployeeID
  based on the latest TaxpayerID 
*******************************************************************/    
SET @varLogMsg = 'Build Temp table #t to hold EmployeeID'   

SELECT EmployeeID into #t
FROM (	SELECT *, ROW_NUMBER() OVER (PARTITION BY TaxpayerID ORDER BY LoadRecordCreateTimestamp DESC) as RN 
	FROM tcsIndividualInfo 
	WHERE mapjobid = @intJobID 
	and LoadRecordCreateTimestamp <= @dteRunDate -- lsh 4/12/16
     ) I 
WHERE I.RN = 1

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                                                           
                                                        
/*************************************************************************                        
	 Move TCS data into the DataIOTCSDemo table                                                              
*************************************************************************/                                              
                                       
SET  @varLogMsg = 'Move TCS data into the DataIOTCSDemo table'                 

INSERT INTO DataIOTCSDemo (
	mapJobID, 
	mapJobRunLogID, 
	mapDirectionFlag, 
	mapSystemID, 
	mapClientID, 
	mapRecordType, 
	mapActionCode, 
	mapErrorCode, 
	RecordType,
	CustomerNumber, 
	EmployeeID, 
	EmployeeIDType, 
	EmployeeLastName, 
	EmployeeFirstName, 
	EmployeeMiddleName, 
	StreetAddress1, 
	StreetAddress2, 
	StreetAddress3, 
	City, 
	ResidenceStateProvince, 
	PostalCode, 
	CountryCode, 
	WorkStateProvince, 
	DateofBirth, 
	Gender, 
	MaritalStatus, 
	Occupation, 
	HireDate, 
	OriginalHireDate, 
	EmploymentTerminationDate, 
	EmploymentStatus, 
	WeeklyScheduledWorkHours, 
	DateofLastSalaryChange, 
	AccommodatesRestrictions, 
	SickPayHours, 
	EmployeeTaxpayerID
) SELECT DISTINCT 
	@intJobID,
	@intJobRunLogID,
	@intDirectionFlag,
	@intSystemID,
	@intClientID,
	NULL,
	NULL,
	NULL,
	'02',
	I.CustomerNumber, 
	I.EmployeeID, 
	I.EmployeeIdentifierTypeCode, 
	I.LastName, 
	I.FirstName, 
	I.MiddleName, 
	I.FirstLineAddress, 
	I.SecondLineAddress, 
	I.ThirdLineAddress, 
	I.CityName, 
	I.SecondaryJurisdictionCode, 
	I.PostalCode, 
	I.CountryCode, 
	I.WorkLocationJurisdictionCode, 
	I.BirthDate, 
	I.GenderCode, 
	I.MaritalStatusCode, 
	I.JobTitleText, 
	I.EmployHireDate, 
	I.OriginalHireDate, 
	I.EmployTerminationDate, 
	I.EmployStatusCode, 
	I.WorkWeekScheduledHourQuantity, 
	I.LastEarningChangeDate, 
	I.AccomodateRestrictionLimitCode, 
	I.AccomodateSickPayHourQuantity, 
	I.TaxpayerID
-- QC #189083	
FROM tcsIndividualInfo I
  INNER JOIN #t t
    ON t.EmployeeID = I.EmployeeID
WHERE I.mapJobID = @intJobID
-- END  QC #189083

/*   REMOVED as part of QC #189083
-- QC #188782
--FROM tcsIndividualInfo I
FROM (	SELECT *, ROW_NUMBER() OVER (PARTITION BY TaxpayerID ORDER BY LoadRecordCreateTimestamp DESC) as RN 
	FROM tcsIndividualInfo 
	WHERE mapjobid = @intJobID 
     ) I 
WHERE I.RN = 1
AND  I.mapJobID = @intJobID
-- END QC #188782
*/


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                                                               


                                                        
/*************************************************************************                        
	 Move TCS data into the DataIOTCSCoverage table                                                              
*************************************************************************/                                              
                                       
SET  @varLogMsg = 'Move TCS data into the DataIOTCSCoverage table'                 

INSERT INTO DataIOTCSCoverage (
	mapJobID, 
	mapJobRunLogID, 
	mapDirectionFlag, 
	mapSystemID, 
	mapClientID, 
	mapRecordType, 
	mapActionCode, 
	mapErrorCode, 
	RecordType, 
	CustomerNumber, 
	EmployeeID, 
	Product, 
	Policy, 
	Division, 
	PolicyEligibilityGroupClass, 
	Choice, 
	EffectiveDateofEmployeeCoverage, 
	CoverageTerminationDate, 
	Earnings, 
	EarningsPeriod, 
	EmployeePostTaxContribution
) SELECT DISTINCT 
	@intJobID,
	@intJobRunLogID,
	@intDirectionFlag,
	@intSystemID,
	@intClientID,
	NULL,
	NULL,
	NULL,
	'03',
	C.CustomerNumber, 
	C.EmployeeID, 
	C.ProductID, 
	C.PolicyID, 
	C.DivisionID, 
	C.EligibleGroupLabelCode, 
	C.ChoiceID, 
	C.IndividualCoverageEffectiveDate, 
	C.IndividualCoverageTerminationDate, 
	C.PlanEarningsAmount, 
	C.EarningFrequencyModeCode, 
	C.EmployeeAfterTaxContributionPercentage
FROM tcsIndividualCoverageInfo C
-- QC #189083	
  INNER JOIN #t t
    ON t.EmployeeID = C.EmployeeID
-- END  QC #189083    
WHERE C.mapJobID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                                                               



                                                        
/*************************************************************************                        
	 Move TCS data into the DataIOTCSDeduction table                                                              
*************************************************************************/                                              
                                       
SET  @varLogMsg = 'Move TCS data into the DataIOTCSDeduction table'                 

INSERT INTO DataIOTCSDeduction (
	mapJobID, 
	mapJobRunLogID, 
	mapDirectionFlag, 
	mapSystemID, 
	mapClientID, 
	mapRecordType, 
	mapActionCode, 
	mapErrorCode, 
	RecordType, 
	CustomerNumber, 
	EmployeeID, 
	DeductionAmount1, 
	DeductionType1, 
	DeductionPeriod1, 
	DeductionAmount2, 
	DeductionType2, 
	DeductionPeriod2, 
	DeductionAmount3, 
	DeductionType3, 
	DeductionPeriod3, 
	DeductionAmount4, 
	DeductionType4, 
	DeductionPeriod4, 
	DeductionAmount5, 
	DeductionType5, 
	DeductionPeriod5, 
	DeductionAmount6, 
	DeductionType6, 
	DeductionPeriod6, 
	DeductionAmount7, 
	DeductionType7, 
	DeductionPeriod7, 
	DeductionAmount8, 
	DeductionType8, 
	DeductionPeriod8
) SELECT DISTINCT 
	@intJobID,
	@intJobRunLogID,
	@intDirectionFlag,
	@intSystemID,
	@intClientID,
	NULL,
	NULL,
	NULL,
	'04',
	D.CustomerNumber, 
	D.EmployeeID, 
	D.FirstDeductionAmount, 
	D.FirstDeductionComponent, 
	D.FirstDeductionModeCode, 
	D.SecondDeductionAmount, 
	D.SecondDeductionComponent, 
	D.SecondDeductionModeCode, 
	D.ThirdDeductionAmount, 
	D.ThirdDeductionComponent, 
	D.ThirdDeductionModeCode, 
	D.FourthDeductionAmount, 
	D.FourthDeductionComponent, 
	D.FourthDeductionModeCode, 
	D.FifthDeductionAmount, 
	D.FifthDeductionComponent, 
	D.FifthDeductionModeCode, 
	D.SixthDeductionAmount, 
	D.SixthDeductionComponent, 
	D.SixthDeductionModeCode, 
	D.SeventhDeductionAmount, 
	D.SeventhDeductionComponent, 
	D.SeventhDeductionModeCode, 
	D.EighthDeductionAmount, 
	D.EighthDeductionComponent, 
	D.EighthDeductionModeCode
FROM tcsIndividualDeduction D
-- QC #189083	
  INNER JOIN #t t
    ON t.EmployeeID = D.EmployeeID
-- END  QC #189083    
WHERE D.mapJobID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                                                               


/*************************************************************************                        
	 Move TCS data into the DataIOTCSFMLA1 table                                                              
*************************************************************************/                                              
                                       
SET  @varLogMsg = 'Move TCS data into the DataIOTCSFMLA1 table'                 

INSERT INTO DataIOTCSFMLA1 (
	mapJobID, 
	mapJobRunLogID, 
	mapDirectionFlag, 
	mapSystemID, 
	mapClientID, 
	mapRecordType, 
	mapActionCode, 
	mapErrorCode, 
	RecordType, 
	CustomerNumber, 
	EmployeeID, 
	EmployeeWorkMailStreetAddress1, 
	EmployeeWorkMailStreetAddress2
) SELECT DISTINCT 
	@intJobID,
	@intJobRunLogID,
	@intDirectionFlag,
	@intSystemID,
	@intClientID,
	NULL,
	NULL,
	NULL,
	'05',
	FI.CustomerNumber, 
	FI.EmployeeID, 
	FI.WorkFirstLineAddress, 
	FI.WorkSecondLineAddress
FROM tcsFMLAIndividual FI
-- QC #189083	
  INNER JOIN #t t
    ON t.EmployeeID = FI.EmployeeID
-- END  QC #189083    
WHERE FI.mapJobID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                                                               
                          


/*************************************************************************                        
	 Move TCS data into the DataIOTCSFMLA2 table                                                              
*************************************************************************/                                              
                                       
SET  @varLogMsg = 'Move TCS data into the DataIOTCSFMLA2 table'                 

INSERT INTO DataIOTCSFMLA2 (
	mapJobID, 
	mapJobRunLogID, 
	mapDirectionFlag, 
	mapSystemID, 
	mapClientID, 
	mapRecordType, 
	mapActionCode, 
	mapErrorCode, 
	RecordType, 
	CustomerNumber, 
	EmployeeID, 
	HoursWorkedInPast12Months, 
	OfficeName, 
	SalaryorHourlyWageIndicator, 
	ReportingGroup, 
	EmployeeWorkMailStreetAddress3, 
	EmployeeWorkCity, 
	EmployeeWorkPostalCode,	
	WorkOnSaturday, 
	WorkOnSunday, 
	WorkOnMonday, 
	WorkOnTuesday, 
	WorkOnWednesday, 
	WorkOnThursday, 
	WorkOnFriday, 
	ManagerLastName, 
	ManagerFirstName, 
	ManagerMiddleName
) SELECT DISTINCT 
	@intJobID,
	@intJobRunLogID,
	@intDirectionFlag,
	@intSystemID,
	@intClientID,
	NULL,
	NULL,
	NULL,
	'06',
	I.CustomerNumber, 
	I.EmployeeID, 
	I.HoursWorkedLastTwelveMonthsQuantity, 
	I.OfficeName, 
	I.EarningTypeCode, 
	FI.ReportGroupID, 
	FI.WorkThirdLineAddress, 
	FI.WorkCityName, 
	FI.WorkPostalCode, 
	FW.NonWorkDaySaturdayCode, 
	FW.NonWorkDaySundayCode, 
	FW.NonWorkDayMondayCode, 
	FW.NonWorkDayTuesdayCode, 
	FW.NonWorkDayWednesdayCode, 
	FW.NonWorkDayThursdayCode, 
	FW.NonWorkDayFridayCode, 
	FSM.LastName, 
	FSM.FirstName, 
	FSM.MiddleName
FROM tcsIndividualInfo I
	LEFT JOIN tcsFMLAIndividual FI
		ON I.mapJobID = FI.mapJobID
		AND I.EmployeeID = FI.EmployeeID
	LEFT JOIN tcsFMLAWorkSchedule FW
		ON I.mapJobID = FW.mapJobID
		AND I.EmployeeID = FW.EmployeeID
	LEFT JOIN tcsFMLAServiceManager FSM
		ON I.mapJobID = FSM.mapJobID
		AND I.EmployeeID = FSM.EmployeeID
-- QC #189083	
  INNER JOIN #t t
    ON t.EmployeeID = I.EmployeeID	
-- END  QC #189083	
WHERE I.mapJobID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                                                               
                          
/*************************************************************************                        
	 Update Manager Email
	 
	 AccessTypeCode -> 
	 	BE = Business Email Addr
	 	HE = Home Email,
	 	BP = Business Phone,
	 	HP = Home Phone
*************************************************************************/                                              
SET  @varLogMsg = 'Update DataIOTCSFMLA2 - Manager Email'     

UPDATE	DIO
SET	ManagerEmail = IA.AccessDetail
FROM	DataIOTCSFMLA2 DIO
	INNER JOIN tcsFMLAIndividualAccess IA
		ON  IA.mapJobID = DIO.mapJobID
		AND IA.EmployeeID = DIO.EmployeeID
WHERE	DIO.mapJobID = @intJobID
AND	IA.AccessTypeCode = 'BE'
AND	IA.IndividualCode = 'M'

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR      

-- QC #189083
DROP TABLE #t
-- END  QC #189083

END TRY                                                              
                                                              
BEGIN CATCH                                   
                                                                
                                                                  
      --Get the SP Name                                                                
   SELECT @varSPName = OBJECT_NAME(@@PROCID)                                                                
                                                                
   -- Store the Error Message in the var                                                                
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                             
                                                            
   --This will Raise the Error with the SP Name :: Error Message Set Above                                                                
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                                                                
                                    
   /*************************************************************************                                                                
    Log Error and Conclude Job Logging to mapDataProcessorMonitor                                                                
   *************************************************************************/                                                                
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0                                                                
                                                                   
                                                                   
   RAISERROR(@varMessage, 16, 1)                                                                
                                                                
   END CATCH; 

go
dba.stagetodbo
go
