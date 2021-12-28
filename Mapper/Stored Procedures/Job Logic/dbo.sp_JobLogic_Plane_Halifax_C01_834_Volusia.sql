CREATE PROCEDURE stage.sp_JobLogic_Plane_Halifax_C01_834_Volusia          

 (            

  @intEmployersID   as int,             

  @intJobsID      as int,            

  @intLogLoadID    as int,            

  @intTestMode    as int,            

  @intAuditMode    as int,            

  @intTrackChanges as int            

 )            

          

          

AS          

          

/******************************************************************          

Purpose : This Proc will run Job specific logic for the 834 data feed from JC Resorts          

  to Kaiser Medical for Plane.Biz          

          

Inputs  :   EmployersID          

   JobID          

   LoadLogID          

   TestMode          

   AuditMode          

   TrackChanges          

            

Returns :   None          

          

Authors : Gopala     10/21/2013          

          

History:           
11/15/2017 - Task0202237    S.Powell  - Updated hardcoded dates to next year. 

          

Notes:            

          

Sample:          

          

DECLARE @intEmployersID  int          

DECLARE @intJobsID  int          

DECLARE @intLogLoadID  int          

DECLARE @intTestMode  int          

DECLARE @intAuditMode  int          

DECLARE @intTrackChanges int          

          

SET  @intEmployersID  = 10021          

SET  @intJobsID    = 3158          

SET  @intLogLoadID   = -1          

SET  @intTestMode   = 1          

SET  @intAuditMode  = 0          

SET  @intTrackChanges = 0          

          

EXEC  [dbo].[sp_JobLogic_Plane_Halifax_C01_834_EyeMed] @intEmployersID,           

                 @intJobsID,          

                 @intLogLoadID,          

                 @intTestMode,          

                 @intAuditMode,          

                 @intTrackChanges          

*******************************************************************/          

          

DECLARE @intError    int          

DECLARE @varMessage    varchar(255)          

DECLARE @varSPName    varchar(50)          

          

DECLARE @numIsaRecordID   numeric          

DECLARE @numGsRecordID   numeric          

DECLARE @numStRecordID   numeric          

DECLARE @num1000C    numeric          

          

DECLARE @varIsaID    varchar(15)          

DECLARE @varGsID    varchar(15)          

DECLARE @varStID    varchar(15)          

          

DECLARE @varBGN08    varchar(2)          

          

DECLARE @varStoredProc   varchar(200)          

DECLARE @varLogMsg    varchar(200)          

          

DECLARE @intFileLoadLogID  int          

          

/*          

 DECLARE @intEmployersID  int          

 DECLARE @intJobsID   int          

 DECLARE @intLogLoadID  int          

 DECLARE @intTestMode  int          

 DECLARE @intAuditMode  int          

 DECLARE @intTrackChanges int          

          

 SET  @intEmployersID  = 10021          

 SET  @intJobsID    = 3158          

 SET  @intLogLoadID   = -1          

 SET  @intTestMode   = 1          

 SET  @intAuditMode  = 1          

 SET  @intTrackChanges = 0          

*/          

          

          

SET NOCOUNT ON          

          

SET @intFileLoadLogID = @intLogLoadID          

          

SET @varStoredProc = 'sp_JobLogic_Plane_Halifax_C01_834_Volusia'          

          

SET @varLogMsg = 'sp_834_GetInterchangeCtrlNumber'           

          

EXEC sp_834_GetInterchangeCtrlNumber  @intEmployersID,           

          @intJobsID,           

          @varIsaID OUTPUT                 

               

IF @@ERROR != 0           

 BEGIN          

  SET  @intError = 10          

  GOTO  ERRORHANDLER          

 END          

           

SET @varGsID = '1'          

SET @varStID = '0001'          

          

IF @intAuditMode IS NULL          

 BEGIN          

  SET @intError = 2          

  GOTO ERRORHANDLER          

 END          

          

SET @varBGN08 = ''          

IF @intAuditMode = 1          

 SET @varBGN08 = '4'          

ELSE          

 IF @intAuditMode = 0          

  SET @varBGN08 = '2'          

            

          

/*******************************          

  ISA          

*******************************/          

SET @varLogMsg = '834 Header Mapping'            

          

EXEC @numIsaRecordID = sp_834_InsertISA @intEmployersID, @intJobsID, @intLogLoadID, 0, --@intTestMode,           

          @varISA01 = '00',           

          @varISA02 = '          ',           

          @varISA03 = '00',           

          @varISA04 = '          ',           

          @varISA05 = 'ZZ',           

    @varISA06 = '010278678',           

          @varISA07 = 'ZZ',           

          @varISA08 = '36-3086057',           

          @varISA11 = 'U',           

          @varISA12 = '00401',           

          @varISA13 = @varIsaID,           

          @varISA14 = '0',           

          @varISA16 = '>'                

          

/************************          

 GS          

************************/          

EXEC @numGsRecordID = sp_834_InsertGS @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,           

          @varGS01 = 'BE',           

          @varGS02 = '010278678',           

          @varGS03 = '36-3086057',           

          @varGS06 = @varGsID,           

          @varGS07 = 'X',           

          @varGS08 = '004010X095A1',           

          @numIsaRecordID = @numIsaRecordID,           

          @numParentRecordID = @numIsaRecordID          

           

          

/***********************          

 ST          

***********************/          

EXEC @numStRecordID = sp_834_InsertST @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,           

          @varST02 = @varStID,           

          @numIsaRecordID = @numIsaRecordID,           

          @numGsRecordID = @numGsRecordID,           

          @numParentRecordID = @numGsRecordID          

          

          

/*********************          

 BGN          

*********************/          

EXEC sp_834_InsertBGN     @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,           

          @varBGN01 = '00',           

          @varBGN08 = @varBGN08,           

          @intSendTimeCode = 1,           

          @numIsaRecordID = @numIsaRecordID,           

          @numGsRecordID = @numGsRecordID,           

          @numStRecordID = @numStRecordID,           

          @numParentRecordID = @numStRecordID          

           

          

IF @@ERROR != 0           

 BEGIN          

  SET  @intError = 10          

  GOTO  ERRORHANDLER          

 END          

          

          

EXEC sp_dp_LogDataProcessorState   @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg            

          

          

/*********************          

 BGN          

*********************/          

/*          

SET @varLogMsg = '834 Transaction Set Policy'           

          

EXEC sp_834_InsertREF_TransactionSetPolicyNumber @intEmployersID, @intJobsID,           

             @intLogLoadID, @intTestMode,           

             @varREF02 = '000000000000PM056110001',           

             @numIsaRecordID = @numIsaRecordID,           

             @numGsRecordID = @numGsRecordID,           

             @numStRecordID = @numStRecordID,           

             @numParentRecordID = @numStRecordID                

          

                 

IF @@ERROR != 0           

 BEGIN          

  SET  @intError = 10          

  GOTO  ERRORHANDLER          

 END          

           

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg                  

*/          

                       

/******************          

 DTP - File Effective Date          

******************/          

SET @varLogMsg = '834 File Effective Date'          

          

DECLARE @varCurrentDate DateTime          

SET @varCurrentDate = CONVERT(varchar, GETDATE(), 112)          

          

EXEC sp_834_InsertDTP_FileEffectiveDate  @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,          

           @varDTP01  = '007',          

           -- @varDTP03  = '20000101',          

           @varDTP03  = @varCurrentDate,          

           @numIsaRecordID  = @numIsaRecordID,           

           @numGsRecordID   = @numGsRecordID,           

           @numStRecordID   = @numStRecordID,           

           @numParentRecordID  = @numStRecordID          

          

          

IF @@ERROR != 0           

 BEGIN          

  SET  @intError = 10          

  GOTO  ERRORHANDLER          

 END          

          

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc,  @varLogMsg                 

          

          

/*******************          

 1000 A - Sponsor Name          

*******************/          

SET @varLogMsg = '834 Loop 1000 Mapping'          

          

EXEC sp_834_InsertN1_1000A_SponsorName @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,           

          'P5',    --@varN101,           

          'HALIFAX',   --@varN102,           

          'FI',    --@varN103,           

          '59-3222299',   --@varN104,           

          @numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID          

           

                   

/*******************          

 1000 B - Payer Name          

*******************/          

EXEC sp_834_InsertN1_1000B_PayerName @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,           

          'IN',    --@varN101,           

          'VHN', --@varN102,           

          'FI',   --@varN103,           

          '59-2663295',  --@varN104,           

          @numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID          

               

          

/*******************          

 1000 C - TPA / Broker Name          

*******************/          

EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,           

              'TV',   --@varN101,           

              'UNUM PLANE.BIZ', --@varN102,           

              'FI',   --@varN103,           

             '010278678',  --@varN104,           

              @numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID          

          

          

IF @@ERROR != 0           

 BEGIN          

  SET  @intError = 10          

  GOTO  ERRORHANDLER          

 END          

          

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg                 

          

                 

/************************************************          

 ***************************************          

  Insert the Dynamic Mapping Group 1          

 ***************************************          

************************************************/          

SET @varLogMsg = 'Dynamic Mapping'          

          

EXEC sp_br_DynamicMapping @intEmployersID,           

       @intJobsID,           

       @intLogLoadID,           

       1          

          

          

IF @@ERROR != 0           

 BEGIN          

  SET  @intError = 10          

  GOTO  ERRORHANDLER          

 END          

          

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg          

          

          

/*************************************************************************          

  834 Conversions          

*************************************************************************/          

SET @varLogMsg = '834 Conversions for Job'          

          

EXEC sp_834_Conversion  @intJobsID          

          

          

IF @@ERROR != 0           

 BEGIN          

  SET  @intError = 10          

  GOTO  ERRORHANDLER          

 END          

          

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg          

     

          

/*************************************************************************          

 834 Field Conversions          

*************************************************************************/          

SET @varLogMsg = '834 Field Conversions'          

          

EXEC sp_834_FieldConversion_Halifax @intEmployersID, @intJobsID          

          

          

IF @@ERROR != 0           

 BEGIN          

  SET  @intError = 10          

  GOTO  ERRORHANDLER          

 END          

          

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg          

          

          

/*************************************************************************          

 Pre track changes Job Logic  (normally all custom logic done HERE)          

*************************************************************************/          

          

SET @varLogMsg = '834 Pre Track Changes Job Logic'          

          

DECLARE @intPbBeforeElections  int            

            

EXEC sp_mapGetDBRegValue              

    @intEmployersID,             

    @intJobsID,             

    'pbBeforeElections',               

    @intPbBeforeElections OUTPUT            

            

IF(ISNULL(@intPbBeforeElections,'') = '1')            

BEGIN            

 UPDATE  DTP348            

 --SET  DTP03_Date_Time_Period    = '20140101'            

 SET  DTP03_Date_Time_Period    = '20170101'    -- Task0202237 - SP - Updated from '20160101'  

 FROM DataOut834DTP DTP348            

 WHERE DTP348.mapJobsID     = @intJobsID            

 AND  DTP348.DTP01_Date_Time_Qualifier = '348'            

 AND  DTP348.IncludeInFile    = 1            

END            

ELSE             

BEGIN            

 UPDATE  DTP348            

 --SET  DTP03_Date_Time_Period    = '20150101'            

 SET  DTP03_Date_Time_Period    = '20180101' -- Task0202237 - SP - Updated from '20170101'  

 FROM DataOut834DTP DTP348            

 WHERE DTP348.mapJobsID     = @intJobsID            

 AND  DTP348.DTP01_Date_Time_Qualifier = '348'            

 AND  DTP348.IncludeInFile    = 1            

END        

    

Update DTP356    

 Set DTP03_Date_Time_Period = ADTP356.DTP03_Date_Time_Period    

From DataOut834DTP DTP356    

INNER JOIN ArchiveDataOut834DTP ADTP356    

      ON DTP356.mapJobsID = ADTP356.mapJobsID    

      AND DTP356.MapperID = ADTP356.MapperID    

      AND DTP356.[mapSegmentID] = ADTP356.[mapSegmentID]    

      AND DTP356.[mapDMTableID] = ADTP356.[mapDMTableID]    

      AND ISNULL(DTP356.[AdditionalInformation],'') = ISNULL(ADTP356.[AdditionalInformation],'')     

Where DTP356.mapJobsID = @intJobsID    

And DTP356.DTP01_Date_Time_Qualifier = '356'    

And DTP356.ActionFlag = 'C'     

        

/*************************************************************************          

 834 Track Changes          

*************************************************************************/          

SET @varLogMsg = '834 Track Changes'           

          

EXEC sp_TrackChanges_834_Standard @intEmployersID, @intJobsID, @intTestMode, @intLogLoadID, @intAuditMode          

               

          

IF @@ERROR != 0           

 BEGIN          

  SET  @intError = 10          

  GOTO  ERRORHANDLER          

 END          

          

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg               

          

          

          

          

/******************************************************************        

Set Plan Coverage Description        

*******************************************************************/        

Select BAFFEC.PersonsID,        

  Case        

   When Max (BAFFEC.ProductsID) Is Null Then ''        

   When Max (BAFFEC.ProductsID) <= '3' Then 'H'        

   When Min (BAFFEC.ProductsID) > '3' Then 'D'        

   When Max (BAFFEC.ProductsID) > '3'        

    And Min (BAFFEC.ProductsID) <= '3' Then 'HD'        

   Else ''        

    End As EmpCoverage,   

  Case        

   When Max (BAFFSC.ProductsID) Is Null Then ''        

   When Max (BAFFSC.ProductsID) <= '3' Then 'H'        

   When Min (BAFFSC.ProductsID) > '3' Then 'D'        

   When Max (BAFFSC.ProductsID) > '3'        

    And Min (BAFFSC.ProductsID) <= '3' Then 'HD'        

   Else ''        

  End As SpouseCoverage,        

  Case        

   When Max (BAFFCC.ProductsID) Is Null Then ''        

   When Max (BAFFCC.ProductsID) <= '3' Then 'H'        

   When Min (BAFFCC.ProductsID) > '3' Then 'D'        

   When Max (BAFFCC.ProductsID) > '3'        

    And Min (BAFFCC.ProductsID) <= '3' Then 'HD'        

   Else ''        

  End As ChildCoverage,      

  COUNT (Distinct BAFFCC.DependentsID) As ChildCount,       

  space(255) As PlanCoverageDescription,        

  space(255) As CoverageLevelCode        

Into #TmpPCDesc        

FROM DataOut834HD HD          

  Left Outer JOIN DataOutSingleBAFFEmployees BAFFEM          

   ON  HD.[mapJobsID] = BAFFEM.[mapJobsID]          

   AND HD.[PersonsID] = BAFFEM.[PersonsID]          

 Left Outer JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC         

  ON BAFFEM.mapJobsID = BAFFEC.mapJobsID        

  AND BAFFEM.MapperID = BAFFEC.MapperID        

  AND BAFFEC.OptionsID = 1        

 Left Outer JOIN DataOutSingleBAFFDependents BAFFSE           

  ON BAFFEM.mapJobsID = BAFFSE.mapJobsID        

  AND BAFFEM.PersonsMapperID = BAFFSE.PersonsMapperID        

  And BAFFSE.DependentRelationID = 2        

 Left Outer JOIN DataOutSingleBAFFDependentCoverage BAFFSC        

  ON BAFFSE.mapJobsID = BAFFSC.mapJobsID        

  AND BAFFSE.MapperID = BAFFSC.MapperID        

  AND BAFFEC.ProductsID = BAFFSC.ProductsID        

  AND BAFFSC.OptionsID = 1        

 Left Outer JOIN DataOutSingleBAFFDependents BAFFCE           

  ON BAFFEM.mapJobsID = BAFFCE.mapJobsID        

  AND BAFFEM.PersonsMapperID = BAFFCE.PersonsMapperID        

  And BAFFCE.DependentRelationID = 1        

 Left Outer JOIN DataOutSingleBAFFDependentCoverage BAFFCC        

  ON BAFFCE.mapJobsID = BAFFCC.mapJobsID        

  AND BAFFCE.MapperID = BAFFCC.MapperID        

  AND BAFFEC.ProductsID = BAFFCC.ProductsID        

  AND BAFFCC.OptionsID = 1        

WHERE HD.[mapJobsID] = @intJobsID          

AND  BAFFEC.ProductsID In ('1','2','3','4','5','6')        

Group By BAFFEC.PersonsID        

        

Select Distinct BAFFEC.PersonsID        

Into #DroppedCov        

FROM DataOut834HD HD          

  Left Outer JOIN DataOutSingleBAFFEmployees BAFFEM          

   ON  HD.[mapJobsID] = BAFFEM.[mapJobsID]          

   AND HD.[PersonsID] = BAFFEM.[PersonsID]          

 Left Outer JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC         

  ON BAFFEM.mapJobsID = BAFFEC.mapJobsID        

  AND BAFFEM.MapperID = BAFFEC.MapperID        

  AND BAFFEC.OptionsID In (1,3)        

 Left Outer JOIN DataOutSingleBAFFDependents BAFFSE           

  ON BAFFEM.mapJobsID = BAFFSE.mapJobsID        

  AND BAFFEM.PersonsMapperID = BAFFSE.PersonsMapperID     

  And BAFFSE.DependentRelationID = 2        

 Left Outer JOIN DataOutSingleBAFFDependentCoverage BAFFSC        

  ON BAFFSE.mapJobsID = BAFFSC.mapJobsID        

  AND BAFFSE.MapperID = BAFFSC.MapperID        

  AND BAFFEC.ProductsID = BAFFSC.ProductsID        

  AND BAFFSC.OptionsID In (1,3)        

 Left Outer JOIN DataOutSingleBAFFDependents BAFFCE           

  ON BAFFEM.mapJobsID = BAFFCE.mapJobsID        

  AND BAFFEM.PersonsMapperID = BAFFCE.PersonsMapperID        

  And BAFFCE.DependentRelationID = 1        

 Left Outer JOIN DataOutSingleBAFFDependentCoverage BAFFCC        

  ON BAFFCE.mapJobsID = BAFFCC.mapJobsID        

  AND BAFFCE.MapperID = BAFFCC.MapperID        

  AND BAFFEC.ProductsID = BAFFCC.ProductsID        

  AND BAFFCC.OptionsID In (1,3)        

 Left Outer Join #TmpPCDesc T        

  On T.PersonsID = HD.PersonsID        

WHERE        

  HD.[mapJobsID] = @intJobsID          

 AND BAFFEC.ProductsID In ('1','2','3','4','5','6')        

 And IsNull ( T.PersonsID,'') = ''        

        

Insert Into #TmpPCDesc (        

 PersonsID,        

 EmpCoverage,        

 SpouseCoverage,        

 ChildCoverage,       

 ChildCount,       

 PlanCoverageDescription,        

 CoverageLevelCode)        

Select BAFFEC.PersonsID,        

  Case        

   When Max (BAFFEC.ProductsID) Is Null Then ''        

   When Max (BAFFEC.ProductsID) <= '3' Then 'H'        

   When Min (BAFFEC.ProductsID) > '3' Then 'D'        

   When Max (BAFFEC.ProductsID) > '3'        

    And Min (BAFFEC.ProductsID) <= '3' Then 'HD'        

   Else ''        

    End As EmpCoverage,        

  Case        

   When Max (BAFFSC.ProductsID) Is Null Then ''        

   When Max (BAFFSC.ProductsID) <= '3' Then 'H'        

   When Min (BAFFSC.ProductsID) > '3' Then 'D'        

   When Max (BAFFSC.ProductsID) > '3'        

    And Min (BAFFSC.ProductsID) <= '3' Then 'HD'        

   Else ''        

  End As SpouseCoverage,        

  Case        

   When Max (BAFFCC.ProductsID) Is Null Then ''        

   When Max (BAFFCC.ProductsID) <= '3' Then 'H'        

   When Min (BAFFCC.ProductsID) > '3' Then 'D'        

   When Max (BAFFCC.ProductsID) > '3'        

    And Min (BAFFCC.ProductsID) <= '3' Then 'HD'        

   Else ''        

  End As ChildCoverage,       

  COUNT (Distinct BAFFCC.DependentsID),       

  space(255) As PlanCoverageDescription,        

  space(255) As CoverageLevelCode        

FROM DataOut834HD HD          

  Left Outer JOIN DataOutSingleBAFFEmployees BAFFEM          

   ON  HD.[mapJobsID] = BAFFEM.[mapJobsID]          

   AND HD.[PersonsID] = BAFFEM.[PersonsID]          

 Left Outer JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC         

  ON BAFFEM.mapJobsID = BAFFEC.mapJobsID        

  AND BAFFEM.MapperID = BAFFEC.MapperID        

  AND BAFFEC.OptionsID In (1,3)        

 Left Outer JOIN DataOutSingleBAFFDependents BAFFSE           

  ON BAFFEM.mapJobsID = BAFFSE.mapJobsID        

  AND BAFFEM.PersonsMapperID = BAFFSE.PersonsMapperID        

  And BAFFSE.DependentRelationID = 2        

 Left Outer JOIN DataOutSingleBAFFDependentCoverage BAFFSC        

  ON BAFFSE.mapJobsID = BAFFSC.mapJobsID        

  AND BAFFSE.MapperID = BAFFSC.MapperID        

  AND BAFFEC.ProductsID = BAFFSC.ProductsID        

  AND BAFFSC.OptionsID In (1,3)        

 Left Outer JOIN DataOutSingleBAFFDependents BAFFCE           

  ON BAFFEM.mapJobsID = BAFFCE.mapJobsID        

  AND BAFFEM.PersonsMapperID = BAFFCE.PersonsMapperID        

  And BAFFCE.DependentRelationID = 1        

 Left Outer JOIN DataOutSingleBAFFDependentCoverage BAFFCC        

  ON BAFFCE.mapJobsID = BAFFCC.mapJobsID        

  AND BAFFCE.MapperID = BAFFCC.MapperID        

  AND BAFFEC.ProductsID = BAFFCC.ProductsID        

  AND BAFFCC.OptionsID In (1,3)        

/*     

 Inner Join ArchiveDataOut834HD AHD        

  On AHD.mapJobsID = HD.mapJobsID        

  And AHD.MapperID = HD.MapperID          

  And AHD.mapSegmentID = HD.mapSegmentID          

  And AHD.mapDMTableID = HD.mapDMTableID        

  And ISNULL(AHD.ProductBAFFCode,'') = ISNULL(HD.ProductBAFFCode,'')        

  And AHD.IncludeInFile = 1        

  And (   (    (   IsNull (BAFFEC.ProductsID,4) <= 3        

       or IsNull (BAFFSC.ProductsID,4) <= 3        

       or IsNull (BAFFCC.ProductsID,4) <= 3)        

     and charindex ('H',AHD.HD04_Plan_Cvrg_Description) > 0)        

    or (    (   IsNull (BAFFEC.ProductsID,0) > 3        

             or IsNull (BAFFSC.ProductsID,0) > 3        

             or IsNull (BAFFCC.ProductsID,0) > 3)        

        and charindex ('D',AHD.HD04_Plan_Cvrg_Description) > 0))        

*/    

 Inner Join #DroppedCov DC        

  On DC.PersonsID = HD.PersonsID        

WHERE        

  HD.[mapJobsID] = @intJobsID          

 AND BAFFEC.ProductsID In ('1','2','3','4','5','6')        

Group By BAFFEC.PersonsID        

        

Update #TmpPCDesc   

 Set PlanCoverageDescription = '^00^'        

         + EmpCoverage        

         + '^'        

         + SpouseCoverage        

         + '^'        

         + ChildCoverage        

         + '^'        

         + Case        

          When EmpCoverage = 'H' And SpouseCoverage = '' And ChildCoverage = '' Then 'EPO'        

          When EmpCoverage = 'D' And SpouseCoverage = '' And ChildCoverage = '' Then 'DENTAL'        

          When EmpCoverage = 'HD' And SpouseCoverage = '' And ChildCoverage = '' Then 'EPOD'        

          When EmpCoverage = 'D' And (SpouseCoverage <> '' or ChildCoverage <> '') Then 'DENTAL2'        

          When EmpCoverage = 'HD' And (SpouseCoverage <> '' or ChildCoverage <> '') Then 'EPOD2'        

          Else 'EPO'        

           End,        

  CoverageLevelCode = Case        

        When EmpCoverage <> '' And SpouseCoverage = '' And ChildCoverage = '' Then 'EMP'        

        When EmpCoverage <> '' And SpouseCoverage <> '' And ChildCoverage = '' Then 'ESP'        

        When EmpCoverage <> '' And SpouseCoverage <> '' And ChildCoverage <> '' Then 'FAM'        

        When EmpCoverage <> '' And SpouseCoverage = '' And ChildCoverage <> '' Then      

   Case ChildCount     

    When 1 Then 'E1D'      

    When 2 Then 'E2D'       

    Else 'ECH'      

   End       

        Else 'EPO'        

       End        

From #TmpPCDesc        

/*      

E1D for 1 dependent,       

E2D for 2 and Fam for more than that?  And when does ECH get used?      

Fam for spouse and any dependent children?      

*/      

      

      

UPDATE  HD          

SET  HD04_Plan_Cvrg_Description = PlanCoverageDescription,        

  HD05_Coverage_Level_Code = Case When HD.IsSubscriber = 1 Then T.CoverageLevelCode End        

FROM DataOut834HD HD          

  INNER JOIN #TmpPCDesc T        

   ON  HD.[PersonsID] = T.[PersonsID]          

WHERE HD.[mapJobsID] = @intJobsID     

/**********************************************************************************************************/    

And HD.PersonsId Not In (39757490,39759681)    

/**********************************************************************************************************/    

         

          

IF @@ERROR != 0           

 BEGIN          

  SET  @intError = 10          

  GOTO  ERRORHANDLER          

 END          

          

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg          

          

/*************************************************************************          

 Post track changes Job Logic           

 (NOT STANDARD 834 Protocol!!!  DO NOT ADD CODE HERE UNLESS WE ARE DOING SPECIAL TC WORK)          

*************************************************************************/          

          

SET @varLogMsg = '834 Pre Track Changes Job Logic'          

    

          

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------    

-- Removed to exclude Term records.    

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------    

    

UPDATE  DTP349            

SET  DTP349.IncludeInFile = 99        

FROM DataOut834DTP DTP349          

Left Outer Join #DroppedCov DC        

 On DC.PersonsID = DTP349.PersonsID        

WHERE DTP349.[mapJobsID]     = @intJobsID            

 AND DTP349.DTP01_Date_Time_Qualifier = '349'            

 And DC.PersonsID Is Null        

        

UPDATE  DTP349            

--SET  [DTP03_Date_Time_Period]   = '20141231'            

SET  [DTP03_Date_Time_Period]   = '20171231' --Updated every Year - Task0202237 - from 20161231  

FROM DataOut834DTP DTP349            

Inner Join #DroppedCov DC        

 On DC.PersonsID = DTP349.PersonsID        

WHERE DTP349.[mapJobsID]     = @intJobsID            

 AND DTP349.DTP01_Date_Time_Qualifier = '349'            

          

UPDATE  DTP348        

--SET  [DTP03_Date_Time_Period]   = '20140101'            

SET  [DTP03_Date_Time_Period]   = '20170101'    -- TASK0202237 -SP- updated every year - from 20160101       

FROM DataOut834DTP DTP348        

Inner Join #DroppedCov DC        

 On DC.PersonsID = DTP348.PersonsID        

WHERE DTP348.[mapJobsID]     = @intJobsID            

 AND DTP348.DTP01_Date_Time_Qualifier = '348'            

        

UPDATE  DTP348        

--SET  DTP03_Date_Time_Period   = '20140101'            

SET  DTP03_Date_Time_Period   = '20170101'  -- Task0202237 - SP- updated every year - from 20160101  

FROM DataOut834DTP DTP348        

Inner Join DataOut834HD HD        

 On HD.mapJobsId = DTP348.mapJobsId        

 And HD.PersonsID = DTP348.PersonsID        

 And HD.HD04_Plan_Cvrg_Description Is Null        

WHERE DTP348.[mapJobsID]     = @intJobsID            

 AND DTP348.DTP01_Date_Time_Qualifier = '348'          

 And HD.ActionFlag = 'T'        

        

Insert Into DataOut834DTP (        

 mapEmployersID,        

 mapJobsID,        

 mapFileLoadLogID,        

 PersonsID,        

 SubscriberMapperID,        

 IsSubscriber,        

 PersonsMapperID,        

 DependentsMapperID,        

 MapperID,        

 mapLoopID,        

 mapSegmentID,        

 mapDMTableID,        

 LoopRepeatCount,        

 SegmentRepeatCount,        

 IsaRecordID,        

 GsRecordID,        

 StRecordID,        

 ParentRecordID,        

 DTP01_Date_Time_Qualifier,        

 DTP02_Date_Time_Format_Qual,        

 DTP03_Date_Time_Period,        

 ProductBAFFCode,        

 OptionBAFFCode,        

 CoverageLevelBAFFCode,        

 AdditionalInformation,        

 CampusProductsID,        

 CampusOptionsID,        

 CampuseeCoverageLevelsID,        

 ProcessOrder,        

 IncludeInFile,        

 ArchiveData,        

 ErrorFlag,        

 ActionFlag)        

Select        

 mapEmployersID,        

 mapJobsID,        

 mapFileLoadLogID,        

 PersonsID,        

 SubscriberMapperID,        

 IsSubscriber,        

 PersonsMapperID,        

 DependentsMapperID,        

 MapperID,        

 mapLoopID,        

 48,        

 115,        

 LoopRepeatCount,        

 SegmentRepeatCount,        

 IsaRecordID,        

 GsRecordID,        

 StRecordID,        

 ParentRecordID,        

 '349',        

 'D8',        

 --'20141231',        

 '20171231',          -- task0202237 - SP - updated from 20161231

 ProductBAFFCode,        

 OptionBAFFCode,        

 CoverageLevelBAFFCode,        

 AdditionalInformation,        

 CampusProductsID,        

 CampusOptionsID,        

 CampuseeCoverageLevelsID,        

 3,        

 IncludeInFile,        

 ArchiveData,        

 ErrorFlag,        

 ActionFlag        

From DataOut834HD HD        

Where HD.mapJobsID = @intJobsID            

 And HD.ActionFlag = 'T'     

     

Update DTP    

 Set IncludeInFile = 199    

From DataOut834DTP DTP    

Where mapjobsid = @intJobsID      

 And DTP01_Date_Time_Qualifier = 349    

 And IncludeInFile = 1    

 And AdditionalInformation Is NULL    

 And MapperID In ( Select MapperId     

      From DataOut834DTP    

      Where mapjobsid = @intJobsID      

       And DTP01_Date_Time_Qualifier = 349    

       And IncludeInFile = 1    

      Group By MapperId    

      Having Count (*) > 1)    

       

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------    

-- Removed to exclude Term records. END    

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------    

    

Update DTP348    

-- Set DTP348.DTP03_Date_Time_Period = '20140101'    

Set DTP348.DTP03_Date_Time_Period = '20170101'  -- Task 0202237 - SP - needs updating every year - update from 20160101

From DataOut834DTP DTP348    

Inner Join DataOut834DTP DTP349    

 On DTP349.mapJobsID = DTP348.mapJobsID    

 And DTP349.MapperID = DTP348.MapperID    

 And DTP349.DTP01_Date_Time_Qualifier = 349    

 And DTP349.IncludeInFile = 1    

Where DTP348.mapjobsid = @intJobsID    

 And DTP348.DTP01_Date_Time_Qualifier = 348    

 And DTP348.IncludeInFile = 1    

    

    

/*    

Update HD        

 Set HD.HD04_Plan_Cvrg_Description = Null        

From DataOut834HD HD        

Where HD.mapJobsID = @intJobsID            

 And HD.ActionFlag = 'T'        

 And HD04_Plan_Cvrg_Description Not Like '%D%'    

-- And HD04_Plan_Cvrg_Description Like '%H%'    

 */    

    

     

Update HD        

 Set HD.HD04_Plan_Cvrg_Description = Null        

From DataOut834HD HD     

Inner Join DataOut834NM1 NM1    

 On NM1.mapJobsID = HD.mapJobsID    

 And NM1.PersonsID = HD.PersonsId    

 And NM1.NM101_Entity_ID_Code = 'IL'    

 And NM1.NM109_ID_Code Is Not Null    

 And NM1.IsSubscriber = 1    

Left Outer Join DataOutSingleBAFFEmployees BAFFEM    

 On BAFFEM.mapJobsID = HD.mapJobsID    

 And Replace (BAFFEM.SSN,'-','') = NM1.NM109_ID_Code    

Left Outer JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC     

  ON BAFFEM.mapJobsID = BAFFEC.mapJobsID    

  AND BAFFEM.MapperID = BAFFEC.MapperID    

Where HD.mapJobsID = @intJobsID            

 And HD.ActionFlag = 'T'        

 And (  HD04_Plan_Cvrg_Description Not Like '%D%' or BAFFEC.PersonsId Is Null)    

    

 Update H    

 Set HD04_Plan_Cvrg_Description = H2.HD04_Plan_Cvrg_Description    

From DataOut834HD H    

Inner Join DataOut834HD H2    

 On H2.mapJobsID = H.mapJobsID    

 And H2.PersonsID = H.PersonsID    

 And H2.IsSubscriber = 0    

 And H2.HD04_Plan_Cvrg_Description Is Not Null    

Where H.mapjobsid = @intJobsID    

And H.IsSubscriber = 1    

And H.HD04_Plan_Cvrg_Description Is Null    

      

Update HD    

 Set HD04_Plan_Cvrg_Description = HDH.HD04_Plan_Cvrg_Description    

From DataOut834HD HD    

Inner Join DataOut834DTP DTP    

 On DTP.mapJobsID = HD.mapJobsID    

 And DTP.MapperID = HD.MapperId    

 And DTP.DTP01_Date_Time_Qualifier = '349'    

-- And DTP.IncludeInFile = 1    

Inner Join ArchiveDataOut834HDHistory HDH    

 On HDH.mapJobsID = HD.mapJobsID    

 And HDH.MapperID = HD.MapperID    

 And HDH.IncludeInFile = 1    

Where    

  HD.mapJobsID = @intJobsID    

 And HD.HD04_Plan_Cvrg_Description <> HDH.HD04_Plan_Cvrg_Description    

      

Update HD        

 Set IncludeInFile = 199        

From DataOut834HD HD        

Where HD.mapJobsID = @intJobsID            

 And HD.HD04_Plan_Cvrg_Description Is Null        

        

Update DMG        

 Set IncludeInFile = 199        

From DataOut834DMG DMG        

Inner Join DataOut834HD HD        

 On HD.mapJobsId = DMG.mapJobsId        

 And HD.MapperId = DMG.MapperId        

 And HD.HD04_Plan_Cvrg_Description Is Null        

Where DMG.mapJobsID = @intJobsID        

 And DMG.IncludeInFile = 1        

        

Update DTP        

 Set IncludeInFile = 199        

From DataOut834DTP DTP        

Inner Join DataOut834HD HD        

 On HD.mapJobsId = DTP.mapJobsId        

 And HD.MapperId = DTP.MapperId        

 And HD.HD04_Plan_Cvrg_Description Is Null        

Where DTP.mapJobsID = @intJobsID        

 And DTP.IncludeInFile = 1        

        

Update INS        

 Set IncludeInFile = 199        

From DataOut834INS INS        

Inner Join DataOut834HD HD        

 On HD.mapJobsId = INS.mapJobsId        

 And HD.MapperId = INS.MapperId        

 And HD.HD04_Plan_Cvrg_Description Is Null        

Where INS.mapJobsID = @intJobsID        

 And INS.IncludeInFile = 1        

        

Update N3        

 Set IncludeInFile = 199        

From DataOut834N3 N3        

Inner Join DataOut834HD HD        

 On HD.mapJobsId = N3.mapJobsId        

 And HD.MapperId = N3.MapperId        

 And HD.HD04_Plan_Cvrg_Description Is Null        

Where N3.mapJobsID = @intJobsID        

 And N3.IncludeInFile = 1        

        

Update N4        

 Set IncludeInFile = 199        

From DataOut834N4 N4        

Inner Join DataOut834HD HD        

 On HD.mapJobsId = N4.mapJobsId        

 And HD.MapperId = N4.MapperId        

 And HD.HD04_Plan_Cvrg_Description Is Null        

Where N4.mapJobsID = @intJobsID        

 And N4.IncludeInFile = 1        

        

Update NM1        

 Set IncludeInFile = 199        

From DataOut834NM1 NM1        

Inner Join DataOut834HD HD        

 On HD.mapJobsId = NM1.mapJobsId        

 And HD.MapperId = NM1.MapperId        

 And HD.HD04_Plan_Cvrg_Description Is Null        

Where NM1.mapJobsID = @intJobsID        

 And NM1.IncludeInFile = 1        

        

Update REF        

 Set IncludeInFile = 199        

From DataOut834REF REF        

Inner Join DataOut834HD HD        

 On HD.mapJobsId = REF.mapJobsId        

 And HD.MapperId = REF.MapperId        

 And HD.HD04_Plan_Cvrg_Description Is Null        

Where REF.mapJobsID = @intJobsID        

 And REF.IncludeInFile = 1        

         

IF @@ERROR != 0           

 BEGIN          

  SET  @intError = 10          

  GOTO  ERRORHANDLER          

 END          

          

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg          

          

          

          

/************************          

 SE          

************************/          

SET @varLogMsg = '834 Trailer Records'          

          

EXEC sp_834_InsertSE @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,           

      @varSE02  = @varStID,           

      @numIsaRecordID = @numIsaRecordID,           

      @numGsRecordID  = @numGsRecordID,           

      @numStRecordID  = @numStRecordID,           

      @numParentRecordID = @numStRecordID--@numGsRecordID          

          

IF @@ERROR != 0           

 BEGIN          

  SET  @intError = 10          

  GOTO  ERRORHANDLER          

 END          

           

          

/************************          

 GE        

************************/          

EXEC sp_834_InsertGE @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,           

      @varGE02  = @varGsID,           

      @numIsaRecordID = @numIsaRecordID,           

      @numGsRecordID  = @numGsRecordID,           

      @numParentRecordID = @numGsRecordID--@numIsaRecordID          

          

IF @@ERROR != 0           

 BEGIN          

  SET  @intError = 10          

  GOTO  ERRORHANDLER          

 END          

           

          

/************************          

 IEA          

************************/          

EXEC sp_834_InsertIEA @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,          

      @varIEA02 = @varIsaID,          

      @numIsaRecordID = @numIsaRecordID          

          

IF @@ERROR != 0           

 BEGIN          

  SET  @intError = 10          

  GOTO  ERRORHANDLER          

 END          

          

          

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg           

          

          

/************************          

Update the RecordID's (ParentRecordID)          

************************/          

SET @varLogMsg = '834 Update Linked RecordIDs'          

          

EXEC sp_834_Update_Linked_RecordID @intEmployersID,           

         @intJobsID,           

         8 --8 is the INS Loop          

          

               

IF @@ERROR != 0           

 BEGIN          

  SET  @intError = 10          

  GOTO  ERRORHANDLER          

 END          

          

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg            

          

          

/************************          

Update the Count for SE          

************************/          

SET @varLogMsg = '834 Update Count for SE'          

               

EXEC sp_834_UpdateCountForSE  @intEmployersID,           

         @intJobsID          

          

          

IF @@ERROR != 0 

 BEGIN          

  SET  @intError = 10          

  GOTO  ERRORHANDLER          

 END          

          

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg           

          

          

RETURN          

          

          

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)
          

 -- Store the Error Message in the var          

 SELECT @varMessage =           

  CASE @intError          

   WHEN 10 THEN 'Error There was a Problem with ' + @varLogMsg          

   ELSE 'General Error at ' + Cast(@intError as varchar)          

  END          

          

 --This will Raise the Error with the SP Name :: Error Message Set Above          

 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')          

           

 /*************************************************************************          

  Log Error and Conclude Job Logging to mapDataProcessorMonitor          

 *************************************************************************/          

 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0, 0          

           

           

 RAISERROR(@varMessage, 16, 1)          

          

 RETURN   




go
dba.stagetodbo
go
