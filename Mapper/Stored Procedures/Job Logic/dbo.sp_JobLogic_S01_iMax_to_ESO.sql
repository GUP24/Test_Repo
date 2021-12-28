Create Procedure stage.sp_JobLogic_S01_iMax_to_ESO  
 (  
  @intClientID  as int,  
  @intJobID  as int,  
  @intSystemID  as int,  
  @intJobRunLogID  as int,  
  @intTestMode  as int,  
  @intAuditMode  as int,  
  @intTrackChanges as int  
 )  
As  
  
Begin  
  
/******************************************************************  
Purpose : This Proc will run the S01 logic for iMax data to ESO  
    
Inputs : ClientID  
  JobID  
  TestMode  
  AuditMode  
  TrackChanges  
    
Returns : None  
  
Authors : Richard Collins  04-Apr-2015  
  
History : Richard Collins  1/12/2016 - QC #204948

          (Comments added by RWC)
          Sean Macklin     2/12/2016 - QC #205045   
          Modified logic to replace Decimal(18,2) for Decimal (18,0)
          to address whole numbers only requirement on file to ESO
        
Notes : New Feed QC #201803  
  
Test Policies  
00907566 00402704   
  
*******************************************************************/  
  
Declare @intError    int  
Declare @varMessage    varchar(255)  
Declare @varSPName    varchar(50)  
  
Declare @varLogMsg    varchar(500)  
Declare @vcRegValue    varchar(255)    
Declare @dteRunDate    DateTime  
  
DECLARE @runDate                                DATETIME                                       
DECLARE @dtePayrollBeginDate                    DATETIME                                                          
DECLARE @dtePayrollEndDate                      DATETIME         
DECLARE @varESOVolLifeOnly   varchar(25)  
DECLARE @varESOPolicy                           varchar(25)  
  
DECLARE @intDaysInJobPeriod                     as int = 1  
  
  
  
/*  
 DECLARE @intClientID  int  
 DECLARE @intJobID  int  
 DECLARE @intJobRunLogID  int  
 DECLARE @intTestMode  int  
 DECLARE @intAuditMode  int  
 DECLARE @intTrackChanges int  
  
 SET  @intClientID  = 22025  
 SET @intJobID   = 3695  
 SET @intJobRunLogID  = -1  
 SET @intTestMode   = 1  
 SET @intAuditMode  = 0  
 SET @intTrackChanges = 0  
*/  
SET NOCOUNT ON      
      
Set @varSPName = 'sp_JobLogic_S01_iMax_to_ESO'   
  
  
/******************************************************************                                                     
   Get JobRunLogID                                                      
 *******************************************************************/                                                      
 Set  @varLogMsg = 'Get JobRunLogID'                                                    
                                               
 Exec sp_mapGetDBRegValue @intClientID,                                                       
     @intJobID,                                                       
     'CurrentJobRunLogID',                                                      
     @vcRegValue OUTPUT                                                      
                                                              
 Set  @intJobRunLogID = @vcRegValue                                                      
                                                       
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                
   
 /******************************************************************                                                     
    Get esoVolLifeOnly  - 0 we use DM for Vol and Basic Life, else we use DM for Vol Only                                                      
  *******************************************************************/                                                      
  Set  @varLogMsg = 'Get esoVolLifeOnly'                                                    
                                                
  Exec sp_mapGetDBRegValue @intClientID,                                                       
      @intJobID,                                                       
      'esoVolLifeOnly',                                                      
      @vcRegValue OUTPUT                                                      
                                                               
  Set  @varESOVolLifeOnly = @vcRegValue                                                      
                                                        
  Set  @varLogMsg = @varLogMsg + ' = ' +  @varESOVolLifeOnly
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg        
  
 /******************************************************************                                                     
    ESO Policy Number  
  *******************************************************************/                                                      
  Set  @varLogMsg = 'Get esoPolicyNumber Registry Key'                                                    
                                                
  Exec sp_mapGetDBRegValue @intClientID,                                                       
      @intJobID,                                                       
      'esoPolicyNumber',                                                      
      @vcRegValue OUTPUT                                                      
                                                               
  Set  @varESOPolicy = @vcRegValue                                                      
                                                 
  Set  @varLogMsg = @varLogMsg + ' = ' +  @varESOPolicy  
    
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg        
   
   
  
/******************************************************************    
  Get Job Run Date,   
*******************************************************************/    
EXEC sp_Util_BAS_PayPeriodDates @intClientID,  
                                @intJobID,  
                                @intDaysInJobPeriod,  --# of days in period  
                                0,  -- do not update LastRunDate  
                                @runDate OUTPUT,  
                                @dtePayrollBeginDate OUTPUT,   
                                @dtePayrollEndDate OUTPUT  
                                  
  
  
SET @varLogMsg = 'Set Run Date'    
   
SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @runDate, 120)    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg    
    
/******************************************************************    
  Call Dynamic Mapping based on esoVolLifeOnly registry key  
*******************************************************************/    
    
IF(@varESOVolLifeOnly = '1')  
BEGIN  
  SET @varLogMsg = 'Dynamic Mapping for Vol and Basic Life'      
      
  EXEC sp_br_DataIO_DynamicMapping @intClientID,      
           @intJobID,      
           @intSystemID,      
           @intJobRunLogID,      
           2  
  
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                
END  
  
IF(@varESOVolLifeOnly = '2')  
BEGIN  
  SET @varLogMsg = 'Dynamic Mapping for Vol Life Only'      
      
  EXEC sp_br_DataIO_DynamicMapping @intClientID,      
           @intJobID,      
           @intSystemID,      
           @intJobRunLogID,      
           3  
  
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                
END  
  
  
           
      
/*************************************************************************      
 CONVERSION      
*************************************************************************/      
SET @varLogMsg = 'Conversions'      
      
EXEC sp_Conversion_ForJobTables @intClientID,       
        @intJobID      
      
      
IF @@ERROR != 0       
 BEGIN      
  SET  @intError = 1      
  GOTO  ERRORHANDLER      
 END      
      
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg      
      
   
  
/*************************************************************************      
 Vol and Basic Life Mapping - varESOVolLifeOnly = 0    
*************************************************************************/      
IF(@varESOVolLifeOnly = '1')  
BEGIN  
  
/*************************************************************************      
       Layout #1 Mapping - VOL Life Only  
  *************************************************************************/      
     
    
  /*************************************************************************      
     VOL Life Mapping - Field 30-32 EmployeeVolLife Amounts Blank for this format  
   *************************************************************************/      
  SET @varLogMsg = 'VOL Life Mapping - Field 30-32 EmployeeVolLife Amounts Blank for this Layout #1'      
    
  UPDATE DIO  
  SET Field30 = NULL,  
      Field31 = NULL,  
      Field32 = NULL  
  FROM DataIOGenericESO DIO  
  WHERE DIO.mapJobID = @intJobID  
  AND   DIO.KeyField3 = @varESOPolicy  
    
  Set  @varLogMsg = @varLogMsg + ' - ' +  Cast (@@rowcount As VarChar)
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg     
  
   /*************************************************************************      
     VOL Life Mapping - Field 27/28 EE Current/Req Life   
     
     QC #205045 - replaced Decimal(18,2) with Decimal(18,0)
    *************************************************************************/      
    SET @varLogMsg = 'VOL Life Mapping - Field 27/28 EE Current/Req Life '      
    
    UPDATE DIO  
    SET Field27 = CAST(ISNULL(BenVolLife.CoverageAmount,0) as Decimal(18,0)),  
        Field28 = CAST(ISNULL(BenVolLife.RequestedCoverageAmount,0) as Decimal(18,0))  
    FROM DataIOGenericESO DIO  
        LEFT JOIN DataIOiMaxBenefit BenVolLife  
          ON BenVolLife.mapJobID = DIO.mapJobID  
          AND BenVolLife.MemberId = DIO.Field43 -- MemberID  
          AND BenVolLife.BenefitType IN ('VOL_LIFE','SUPP_LIFE')  
    WHERE DIO.mapJobID = @intJobID  
    AND   DIO.KeyField3 = @varESOPolicy  
    AND CAST(ISNULL(BenVolLife.RequestedCoverageAmount,0) as Decimal(18,0)) != 0  
    
      
  Set  @varLogMsg = @varLogMsg + ' - ' +  Cast (@@rowcount As VarChar)
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg     
  
  
   /*************************************************************************      
     VOL Life Mapping - Field 29 EE Underwritten Life   
     
     QC #205045 - replaced Decimal(18,2) with Decimal(18,0)
    *************************************************************************/      
    SET @varLogMsg = 'VOL Life Mapping - Field 29 EE Underwritten Life '      
    
    UPDATE DIO  
    SET Field29 = CAST(ISNULL(Field28,0) as Decimal(18,0)) - CAST(ISNULL(Field27,0) as Decimal(18,0))  
    FROM DataIOGenericESO DIO  
    WHERE DIO.mapJobID = @intJobID  
    AND   DIO.KeyField3 = @varESOPolicy  
    AND  ISNULL(Field27,'') != ''  
      
  Set  @varLogMsg = @varLogMsg + ' - ' +  Cast (@@rowcount As VarChar)
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg     
  
  
  
     
     
END  
ELSE  
  
BEGIN  
  
    /*************************************************************************      
     Layout #2 Mapping  
   *************************************************************************/      
     
     
  /*************************************************************************      
     Vol and Basic Life Mapping - Field 27-29 EmployeeVolLife Amounts Blank for this format 
     
     QC #205045 - replaced Decimal(18,2) with Decimal(18,0) 
   *************************************************************************/      
  SET @varLogMsg = 'Vol and Basic Life Mapping - Field 27-29 EmployeeVolLife Amounts Blank for this Layout #2'      
    
  UPDATE DIO  
  SET Field27 = NULL,  
      Field28 = NULL,  
      Field29 = NULL  
  FROM DataIOGenericESO DIO  
  WHERE DIO.mapJobID = @intJobID  
  AND   DIO.KeyField3 = @varESOPolicy  
    
      
  Set  @varLogMsg = @varLogMsg + ' - ' +  Cast (@@rowcount As VarChar)
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg     
  
   /*************************************************************************      
     Vol and Basic Life Mapping - Field 30/31 EE Current/Req Life + Vol Life Volume  
     
     QC #205045 - replaced Decimal(18,2) with Decimal(18,0)
    *************************************************************************/      
    SET @varLogMsg = 'Vol and Basic Life Mapping - Field 30/31 EE Current/Req Life + Vol Life Volumes '      
    
    UPDATE DIO  
    SET Field30 = CAST(ISNULL(BenVolLife.CoverageAmount,0) as Decimal(18,0)) + CAST(ISNULL(BenLife.CoverageAmount,0) as Decimal(18,0)),  
        Field31 = CAST(ISNULL(BenVolLife.RequestedCoverageAmount,0) as Decimal(18,0)) + CAST(ISNULL(BenLife.CoverageAmount,0) as Decimal(18,0))
--        Field31 = CAST(ISNULL(BenVolLife.RequestedCoverageAmount,0) as Decimal(18,0)) + CAST(ISNULL(BenLife.RequestedCoverageAmount,0) as Decimal(18,0))  
    FROM DataIOGenericESO DIO  
        LEFT JOIN DataIOiMaxBenefit BenVolLife  
          ON BenVolLife.mapJobID = DIO.mapJobID  
          AND BenVolLife.MemberId = DIO.Field43 -- MemberID  
          AND BenVolLife.BenefitType IN ('VOL_LIFE','SUPP_LIFE')  
        LEFT JOIN DataIOiMaxBenefit BenLife  
          ON BenLife.mapJobID = DIO.mapJobID  
          AND BenLife.MemberId = DIO.Field43 -- MemberID  
          AND BenLife.BenefitType = 'LIFE'        
    WHERE DIO.mapJobID = @intJobID  
    AND   DIO.KeyField3 = @varESOPolicy  
    -- Send zeros only when there is active coverage  
    AND   (  
             (CAST(ISNULL(BenVolLife.CoverageAmount,0) as Decimal(18,0))  + CAST(ISNULL(BenLife.CoverageAmount,0) as Decimal(18,0)) > 0)  
            OR  
              (CAST(ISNULL(BenVolLife.RequestedCoverageAmount,0) as Decimal(18,0)) + CAST(ISNULL(BenLife.CoverageAmount,0) as Decimal(18,0)) > 0)  
            )  
    And  CAST(ISNULL(BenVolLife.CoverageAmount,0) as Decimal(18,0))  + CAST(ISNULL(BenLife.CoverageAmount,0) as Decimal(18,0)) <
              CAST(ISNULL(BenVolLife.RequestedCoverageAmount,0) as Decimal(18,0)) + CAST(ISNULL(BenLife.CoverageAmount,0) as Decimal(18,0))

  Set  @varLogMsg = @varLogMsg + ' - ' +  Cast (@@rowcount As VarChar)
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg     
  
  
   /*************************************************************************      
     Vol and Basic Life Mapping - Field 32 EE Underwritten Life + Vol Life Volume  
     
     QC #205045 - replaced Decimal(18,2) with Decimal(18,0)
    *************************************************************************/      
    SET @varLogMsg = 'Vol and Basic Life Mapping - Field 32 EE Underwritten Life + Vol Life Volume'      
    
    UPDATE DIO  
    SET Field32 = CAST(ISNULL(Field31,0) as Decimal(18,0)) - CAST(ISNULL(Field30,0) as Decimal(18,0))  
    FROM DataIOGenericESO DIO  
    WHERE DIO.mapJobID = @intJobID  
    AND   DIO.KeyField3 = @varESOPolicy  
    AND  (  
         CAST(ISNULL(Field31,0) as Decimal(18,0)) != 0  
         OR  
         CAST(ISNULL(Field30,0) as Decimal(18,0)) != 0  
         )  
    
      
  Set  @varLogMsg = @varLogMsg + ' - ' +  Cast (@@rowcount As VarChar)
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg     
  
  
   /*************************************************************************      
     Vol and Basic Life Mapping - Field32 set negatives to zero   
    *************************************************************************/      
    SET @varLogMsg = 'Vol and Basic Life Mapping - Field32 set negatives to zero '      
    
    UPDATE DIO  
    SET    Field32 = CASE WHEN Field30 IS NULL THEN NULL ELSE 0 END  
    FROM   DataIOGenericESO DIO  
    WHERE  DIO.mapJobID = @intJobID  
    AND    DIO.KeyField3 = @varESOPolicy  
    AND    CAST(ISNULL(Field32,0) as Decimal(18,0)) < 0  
    
      
  Set  @varLogMsg = @varLogMsg + ' - ' +  Cast (@@rowcount As VarChar)
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
    
    
  
END  
  
  
  
/*************************************************************************      
   Common Mapping - Field 22 EmployeeVolLifeEffectiveDate      
   
   QC #205045 - replaced Decimal(18,2) with Decimal(18,0)
  *************************************************************************/    
  SET @varLogMsg = 'Common Mapping - Field 22 EmployeeVolLifeEffectiveDate'      
  
  UPDATE DIO  
  SET Field22 = Convert(varchar,CAST(Ben.CoverageEffectiveDate as datetime),101)  
  FROM DataIOGenericESO DIO  
    INNER JOIN DataIOiMaxBenefit Ben  
      ON Ben.mapJobID = DIO.mapJobID  
      AND Ben.MemberId = DIO.Field43 -- MemberID  
      AND Ben.BenefitType IN('VOL_LIFE','SUPP_LIFE')  
  WHERE DIO.mapJobID = @intJobID  
  AND   DIO.KeyField3 = @varESOPolicy  
  AND   CAST(ISNULL(Ben.RequestedCoverageAmount,0) as Decimal(18,0)) > 0  
    
  Set  @varLogMsg = @varLogMsg + ' - ' +  Cast (@@rowcount As VarChar)
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg      
  
  
/*************************************************************************      
   Common Mapping - Field 22 EmployeeVolLifeEffectiveDate - No EE Life Spouse Life      
   
   QC #205045 - replaced Decimal(18,2) with Decimal(18,0)
  *************************************************************************/    
  SET @varLogMsg = 'Common Mapping - Field 22 EmployeeVolLifeEffectiveDate - No EE Life Spouse Life'      
  
  UPDATE DIO  
  SET Field22 = Convert(varchar,CAST(Ben.CoverageEffectiveDate as datetime),101)  
  FROM DataIOGenericESO DIO  
    INNER JOIN DataIOiMaxBenefit Ben  
      ON Ben.mapJobID = DIO.mapJobID  
      AND Ben.MemberId = DIO.Field43 -- MemberID  
      AND Ben.BenefitType IN('VOL_SPOUSE_LIFE','SUPP_SPOUSE_LIFE')  
  WHERE DIO.mapJobID = @intJobID  
  AND   DIO.KeyField3 = @varESOPolicy  
  AND   CAST(ISNULL(Ben.RequestedCoverageAmount,0) as Decimal(18,0)) > 0  
  AND   ISNULL(Field22,'') = ''  
    
  Set  @varLogMsg = @varLogMsg + ' - ' +  Cast (@@rowcount As VarChar)
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg      
  
/*************************************************************************      
   Common Mapping - Field 22 EmployeeVolLifeEffectiveDate - - No EE Life or Spouse - Child Life      
   
   QC #205045 - replaced Decimal(18,2) with Decimal(18,0)
  *************************************************************************/    
  SET @varLogMsg = 'Common Mapping - Field 22 EmployeeVolLifeEffectiveDate - No EE Life or Spouse - Child Life'      
  
  UPDATE DIO  
  SET Field22 = Convert(varchar,CAST(Ben.CoverageEffectiveDate as datetime),101)  
  FROM DataIOGenericESO DIO  
    INNER JOIN DataIOiMaxBenefit Ben  
      ON Ben.mapJobID = DIO.mapJobID  
      AND Ben.MemberId = DIO.Field43 -- MemberID  
      AND Ben.BenefitType IN('VOL_CHILD_LIFE','SUPP_CHILD_LIFE')  
  WHERE DIO.mapJobID = @intJobID  
  AND   DIO.KeyField3 = @varESOPolicy  
  AND   CAST(ISNULL(Ben.RequestedCoverageAmount,0) as Decimal(18,0)) > 0  
  AND   ISNULL(Field22,'') = ''  
    
  Set  @varLogMsg = @varLogMsg + ' - ' +  Cast (@@rowcount As VarChar)
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg      
    
  /*************************************************************************      
   Common Mapping - Field 23 EmployeeVolLTDEffectiveDate     
   
   QC #205045 - replaced Decimal(18,2) with Decimal(18,0)
  *************************************************************************/      
  SET @varLogMsg = 'Common Mapping - Field 23 EmployeeVolLTDEffectiveDate '      

	Update DIO
		Set	Field23 = Convert(varchar,CAST(Ben.CoverageEffectiveDate as datetime),101)  
	From DataIOGenericESO DIO  
	Inner Join (Select 
					Ben.MemberId,
					Max (Ben.CoverageEffectiveDate) As CoverageEffectiveDate
				From DataIOiMaxBenefit Ben  
				Where	Ben.mapJobID = @intJobID
					And Ben.BenefitType  Like '%LTD%'
					And Cast (IsNull (Ben.RequestedCoverageAmount,0) as Decimal(18,0)) > 0  
		  		Group By Ben.MemberId) Ben
		On Ben.MemberId = DIO.Field43 -- MemberID  
	WHere	DIO.mapJobID = @intJobID  
		And	DIO.KeyField3 = @varESOPolicy 

  Set  @varLogMsg = @varLogMsg + ' - ' +  Cast (@@rowcount As VarChar)
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg     
  
  
  /*************************************************************************      
   Common Mapping - Field 24 EmployeeVolSTDEffectiveDate      
   
   QC #205045 - replaced Decimal(18,2) with Decimal(18,0)
  *************************************************************************/      
  SET @varLogMsg = 'Common Mapping - Field 24 EmployeeVolSTDEffectiveDate'      
  
  UPDATE DIO  
  SET Field24 =  Convert(varchar,CAST(Ben.CoverageEffectiveDate as datetime),101)  
  FROM DataIOGenericESO DIO  
    INNER JOIN DataIOiMaxBenefit Ben  
      ON Ben.mapJobID = DIO.mapJobID  
      AND Ben.MemberId = DIO.Field43 -- MemberID  
      AND Ben.BenefitType Like '%STD%'
  WHERE DIO.mapJobID = @intJobID  
  AND   DIO.KeyField3 = @varESOPolicy  
  AND   CAST(ISNULL(Ben.RequestedCoverageAmount,0) as Decimal(18,0)) > 0  
    
  Set  @varLogMsg = @varLogMsg + ' - ' +  Cast (@@rowcount As VarChar)
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg     
  
  
  
/*************************************************************************      
 Common Mapping - Field33/34 Emp Vol STD Current/Requested Election  
*************************************************************************/      
SET @varLogMsg = 'Common Mapping - Field33/34 Emp Vol STD Current/Requested Election'      
  
 UPDATE DIO  
 SET    Field33 = '0',  
        Field34 = '01' ,
		Field44 = Cast (IsNull (BenVolSTD.RequestedCoverageAmount,0) as Decimal(18,0)) - Cast (IsNull (BenVolSTD.CoverageAmount,0) as Decimal(18,0))
 FROM DataIOGenericESO DIO  
    INNER JOIN DataIOiMaxBenefit BenVolSTD  
      ON BenVolSTD.mapJobID = DIO.mapJobID  
      AND BenVolSTD.MemberId = DIO.Field43 -- MemberID  
      AND BenVolSTD.BenefitType  Like '%STD%'
      AND CAST(ISNULL(BenVolSTD.RequestedCoverageAmount,0) as Decimal(18,0)) > 0  
 WHERE DIO.mapJobID = @intJobID  
      AND DIO.KeyField3 = @varESOPolicy  
  
	Set  @varLogMsg = @varLogMsg + ' - ' +  Cast (@@rowcount As VarChar)
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
  
/*************************************************************************      
 Common Mapping - Field35/36 Emp Vol LTD Current/Requested Election  
 
 QC #205045 - replaced Decimal(18,2) with Decimal(18,0)
*************************************************************************/      
SET @varLogMsg = 'Common Mapping - Field35/36 Emp Vol LTD Current/Requested Election'      
  
 UPDATE DIO  
 SET    Field35 = '0',  
        Field36 = '01',  
		Field45 = Cast (IsNull (BenVolLTD.RequestedCoverageAmount,0) as Decimal(18,0)) - Cast (IsNull (BenVolLTD.CoverageAmount,0) as Decimal(18,0))
 FROM DataIOGenericESO DIO  
    INNER JOIN DataIOiMaxBenefit BenVolLTD  
      ON BenVolLTD.mapJobID = DIO.mapJobID  
      AND BenVolLTD.MemberId = DIO.Field43 -- MemberID  
      AND BenVolLTD.BenefitType  Like '%LTD%'
      AND CAST(ISNULL(BenVolLTD.RequestedCoverageAmount,0) as Decimal(18,0)) > 0  
 WHERE DIO.mapJobID = @intJobID  
      AND DIO.KeyField3 = @varESOPolicy  
  
Set  @varLogMsg = @varLogMsg + ' - ' +  Cast (@@rowcount As VarChar)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
  
  
  
/*************************************************************************      
 Spouse Vol Life/Supp Life Mapping - Field 37/38 Spouse Current/Req Life + Vol Life Volume  
 
 QC #205045 - replaced Decimal(18,2) with Decimal(18,0)
*************************************************************************/      
SET @varLogMsg = 'Spouse Vol Life/Supp Life Mapping - Field 37/38 Spouse Current/Req Life + Vol Life Volume'      
  
UPDATE DIO  
  SET Field37 = CAST(ISNULL(BenVolLife.CoverageAmount,0) as Decimal(18,0)) + CAST(ISNULL(BenLife.CoverageAmount,0) as Decimal(18,0)),  
      Field38 = CAST(ISNULL(BenVolLife.RequestedCoverageAmount,0) as Decimal(18,0)) + CAST(ISNULL(BenLife.RequestedCoverageAmount,0) as Decimal(18,0))  
FROM DataIOGenericESO DIO  
LEFT JOIN DataIOiMaxBenefit BenVolLife  
  ON BenVolLife.mapJobID = DIO.mapJobID  
  AND BenVolLife.MemberId = DIO.Field43 -- MemberID  
  AND BenVolLife.BenefitType IN ('VOL_SPOUSE_LIFE')  
LEFT JOIN DataIOiMaxBenefit BenLife  
  ON BenLife.mapJobID = DIO.mapJobID  
  AND BenLife.MemberId = DIO.Field43 -- MemberID  
  AND BenLife.BenefitType = 'SUPP_SPOUSE_LIFE'       
WHERE DIO.mapJobID = @intJobID  
AND   DIO.KeyField3 = @varESOPolicy  
AND (  
       (CAST(ISNULL(BenVolLife.CoverageAmount,0) as Decimal(18,0)) + CAST(ISNULL(BenLife.CoverageAmount,0) as Decimal(18,0)) > 0)  
       OR  
       (CAST(ISNULL(BenVolLife.RequestedCoverageAmount,0) as Decimal(18,0)) + CAST(ISNULL(BenLife.RequestedCoverageAmount,0) as Decimal(18,0)) > 0)  
     )  
And  CAST(ISNULL(BenVolLife.CoverageAmount,0) as Decimal(18,0))  + CAST(ISNULL(BenLife.CoverageAmount,0) as Decimal(18,0)) <
              CAST(ISNULL(BenVolLife.RequestedCoverageAmount,0) as Decimal(18,0)) + CAST(ISNULL(BenLife.RequestedCoverageAmount,0) as Decimal(18,0))

  
  
	Set  @varLogMsg = @varLogMsg + ' - ' +  Cast (@@rowcount As VarChar)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg     
  
/*************************************************************************      
 Spouse Vol Life/Supp Life Mapping - Field 39 SP Underwritten amt  
 
 QC #205045 - replaced Decimal(18,2) with Decimal(18,0)
*************************************************************************/      
SET @varLogMsg = 'Spouse Vol Life/Supp Life Mapping - Field 39 SP Underwritten amt'      
  
UPDATE DIO  
SET Field39 = CAST(ISNULL(Field38,0) as Decimal(18,0)) - CAST(ISNULL(Field37,0) as Decimal(18,0))  
FROM DataIOGenericESO DIO  
WHERE DIO.mapJobID = @intJobID  
AND   DIO.KeyField3 = @varESOPolicy  
AND   ISNULL(Field37,'') != ''  
  
  
	Set  @varLogMsg = @varLogMsg + ' - ' +  Cast (@@rowcount As VarChar)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg     
  
/*************************************************************************      
Spouse Vol Life/Supp Life Mapping - Field 39 set negatives to zero   

QC #205045 - replaced Decimal(18,2) with Decimal(18,0)
*************************************************************************/      
SET @varLogMsg = 'Spouse Vol Life/Supp Life Mapping - Field 39 set negatives to zero '      
  
UPDATE DIO  
SET    Field39 = CASE WHEN Field39 IS NULL THEN NULL ELSE 0 END  
FROM   DataIOGenericESO DIO  
WHERE  DIO.mapJobID = @intJobID  
AND    DIO.KeyField3 = @varESOPolicy  
AND    CAST(ISNULL(Field39,0) as Decimal(18,0)) < 0  
  
  
	Set  @varLogMsg = @varLogMsg + ' - ' +  Cast (@@rowcount As VarChar)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
     
     
  
  
/*************************************************************************      
 Child Vol Life/Supp Life Mapping - Field 40/41 Child Current/Req Life + Vol Life Volume  
 
 QC #205045 - replaced Decimal(18,2) with Decimal(18,0)
*************************************************************************/      
SET @varLogMsg = 'Child Vol Life/Supp Life Mapping - Field 40/41 Child Current/Req Life + Vol Life Volume'      
  
UPDATE DIO  
  SET Field40 = CAST(ISNULL(BenVolLife.CoverageAmount,0) as Decimal(18,0)) + CAST(ISNULL(BenLife.CoverageAmount,0) as Decimal(18,0)),  
      Field41 = CAST(ISNULL(BenVolLife.RequestedCoverageAmount,0) as Decimal(18,0)) + CAST(ISNULL(BenLife.RequestedCoverageAmount,0) as Decimal(18,0))  
FROM DataIOGenericESO DIO  
LEFT JOIN DataIOiMaxBenefit BenVolLife  
  ON BenVolLife.mapJobID = DIO.mapJobID  
  AND BenVolLife.MemberId = DIO.Field43 -- MemberID  
  AND BenVolLife.BenefitType = 'VOL_CHILD_LIFE'  
LEFT JOIN DataIOiMaxBenefit BenLife  
  ON BenLife.mapJobID = DIO.mapJobID  
  AND BenLife.MemberId = DIO.Field43 -- MemberID  
  AND BenLife.BenefitType = 'SUPP_CHILD_LIFE'        
WHERE DIO.mapJobID = @intJobID  
AND   DIO.KeyField3 = @varESOPolicy  
AND   ((CAST(ISNULL(BenVolLife.RequestedCoverageAmount,0) as Decimal(18,0)) != 0) OR   
        (CAST(ISNULL(BenLife.RequestedCoverageAmount,0) as Decimal(18,0)) != 0) )  
And  CAST(ISNULL(BenVolLife.CoverageAmount,0) as Decimal(18,0))  + CAST(ISNULL(BenLife.CoverageAmount,0) as Decimal(18,0)) <
              CAST(ISNULL(BenVolLife.RequestedCoverageAmount,0) as Decimal(18,0)) + CAST(ISNULL(BenLife.RequestedCoverageAmount,0) as Decimal(18,0))
    
	Set  @varLogMsg = @varLogMsg + ' - ' +  Cast (@@rowcount As VarChar)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg     
  
/*************************************************************************      
 Child Vol Life/Supp Life Mapping - Field 39 SP Underwritten amt  
*************************************************************************/      
SET @varLogMsg = 'Child Vol Life/Supp Life Mapping - Field 42 SP Underwritten amt'      
  
UPDATE DIO  
SET Field42 = CAST(ISNULL(Field41,0) as Decimal(18,0)) - CAST(ISNULL(Field40,0) as Decimal(18,0))  
FROM DataIOGenericESO DIO  
WHERE DIO.mapJobID = @intJobID  
AND   DIO.KeyField3 = @varESOPolicy  
AND   ISNULL(Field40,'') != ''  
  
  
	Set  @varLogMsg = @varLogMsg + ' - ' +  Cast (@@rowcount As VarChar)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
  
/*************************************************************************      
 Child Vol Life/Supp Life Mapping - Field 42 set negatives to zero   
 
 QC #205045 - replaced Decimal(18,2) with Decimal(18,0)
*************************************************************************/      
SET @varLogMsg = 'Child Vol Life/Supp Life Mapping - Field 42 set negatives to zero '      
  
UPDATE DIO  
SET    Field42 = CASE WHEN Field42 IS NULL THEN NULL ELSE 0 END  
FROM   DataIOGenericESO DIO  
WHERE  DIO.mapJobID = @intJobID  
AND    DIO.KeyField3 = @varESOPolicy  
AND    CAST(ISNULL(Field42,0) as Decimal(18,0)) < 0  
  
	Set  @varLogMsg = @varLogMsg + ' - ' +  Cast (@@rowcount As VarChar)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   


  
/*************************************************************************      
 Set Salary (Field25) and SalaryMode (Field26) 
 Blank to error records in ESO without proper EarningsClass (YY or HY) represented by Field26
 being mapped via conversions to 1 or 2080
*************************************************************************/      
SET @varLogMsg = 'Set Salary (Field25) and SalaryMode (Field26) Blank to error records in ESO without proper EarningsClass'      
  
UPDATE DIO  
SET    Field25 = NULL,
       Field26 = NULL
FROM   DataIOGenericESO DIO  
WHERE  DIO.mapJobID = @intJobID  
AND    ISNULL(Field26,'') NOT IN ('1','2080')
  
	Set  @varLogMsg = @varLogMsg + ' - ' +  Cast (@@rowcount As VarChar)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   


     
/*************************************************************************      
 Error out blank records
 
 QC #205045 - replaced Decimal(18,2) with Decimal(18,0)
*************************************************************************/      
SET @varLogMsg = 'Error out blank records'
  
UPDATE DIO  
SET    mapErrorCode = 99
FROM   DataIOGenericESO DIO  
WHERE  DIO.mapJobID = @intJobID  
	And DIO.mapRecordType = 'D'  
	And Cast (IsNull (DIO.Field27,0) as Decimal(18,0)) = 0
 	And Cast (IsNull (DIO.Field28,0) as Decimal(18,0)) = 0
 	And Cast (IsNull (DIO.Field29,0) as Decimal(18,0)) = 0
 	And Cast (IsNull (DIO.Field30,0) as Decimal(18,0)) = 0
 	And Cast (IsNull (DIO.Field31,0) as Decimal(18,0)) = 0
 	And Cast (IsNull (DIO.Field32,0) as Decimal(18,0)) = 0
 	And Cast (IsNull (DIO.Field37,0) as Decimal(18,0)) = 0
 	And Cast (IsNull (DIO.Field38,0) as Decimal(18,0)) = 0
 	And Cast (IsNull (DIO.Field39,0) as Decimal(18,0)) = 0
 	And Cast (IsNull (DIO.Field40,0) as Decimal(18,0)) = 0
 	And Cast (IsNull (DIO.Field41,0) as Decimal(18,0)) = 0
 	And Cast (IsNull (DIO.Field42,0) as Decimal(18,0)) = 0
	And IsNull (DIO.Field33,'') <> '0'
	And IsNull (DIO.Field34,'') <> '01'
	And IsNull (DIO.Field35,'') <> '0'
	And IsNull (DIO.Field36,'') <> '01'
  
  
	Set  @varLogMsg = @varLogMsg + ' - ' +  Cast (@@rowcount As VarChar)
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
     

/*************************************************************************      
 Error out records where election = requested
*************************************************************************/      
SET @varLogMsg = 'Error out records where election = requested'
  
UPDATE DIO  
SET    mapErrorCode = 99
FROM   DataIOGenericESO DIO  
WHERE  DIO.mapJobID = @intJobID  
	And DIO.mapRecordType = 'D' 
	And Cast (IsNull (Field29,0) as Decimal(18,0)) = 0.00
	And Cast (IsNull (Field39,0) as Decimal(18,0)) = 0.00
	And Cast (IsNull (Field42,0) as Decimal(18,0)) = 0.00
	And Cast (IsNull (Field32,0) as Decimal(18,0)) = 0.00
	And Field34 Is Null
	And Field36 Is Null

	Set  @varLogMsg = @varLogMsg + ' - ' +  Cast (@@rowcount As VarChar)
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   

RETURN  
  
ErrorHandler:  
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)
	
	
  
 -- Store the Error Message in the var  
 Select @varMessage =   
  Case @intError  
   When 1 Then 'Error: There was a problem with ' + @varLogMsg + '.'  
   Else 'General Error at ' + Cast(@intError as varchar)  
  End  
  
 --This will Raise the Error with the SP Name :: Error Message Set Above  
 Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
   
 /*************************************************************************  
  Log Error and Conclude Job Logging to mapDataProcessorMonitor  
 *************************************************************************/  
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0  
   
   
 RaisError(@varMessage, 16, 1)  
  
 Return  
  
End
Go

Exec dba.stagetodbo
Go
