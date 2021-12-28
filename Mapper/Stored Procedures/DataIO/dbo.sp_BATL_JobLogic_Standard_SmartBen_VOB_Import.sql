create procedure stage.sp_BATL_JobLogic_Standard_SmartBen_VOB_Import (
 @intClientID as int,
 @intJobID as int,
 @intSystemID as int,
 @intJobRunLogID as int,
 @intTestMode as int,
 @intAuditMode as int,
 @intTrackChanges as int)

As Begin

 /******************************************************************
 Purpose : This Proc will run logic for standard Smart Ben VOB files

 Inputs : ClientID
 JobID
 TestMode
 AuditMode
 TrackChanges

 Returns : None

 Authors : Sean Macklin 16-May-2014

 History : Sean Macklin 16-May-2014 QC# 192757
 Took existing sp_BATL_JobLogic_Standard_SmartBen_VOB_Import and added Smar Ben mapping at end.

	 Seamus Cunningham 06-Oct-2014
		QC# 197025: Global Date Issue for SmartBen Client

 Notes :

 *******************************************************************/

 DECLARE @intError int
 DECLARE @varMessage varchar(255)
 DECLARE @varSPName varchar(50)

 DECLARE @varStoredProc varchar(200)
 DECLARE @varLogMsg varchar(500)
 DECLARE @vcRegValue varchar(255)
 DECLARE @varChangesOnly varchar(255)
 DECLARE @VBUseChangeView varchar(255)

 /*
 DECLARE @intClientID int
 DECLARE @intJobID int
 DECLARE @intJobRunLogID int
 DECLARE @intTestMode int
 DECLARE @intAuditMode int
 DECLARE @intTrackChanges int
 DECLARE @intSystemID int

 SET @intClientID = 30000
 SET @intJobID = 2364
 SET @intJobRunLogID = -1
 SET @intTestMode = 1
 SET @intAuditMode = 0
 SET @intTrackChanges = 0
 SEt @intSystemID = 3

 exec sp_BATL_JobLogic_Standard_BenefitFocus_VOB_Import
 @intClientID ,
 @intJobID ,
 @intSystemID ,
 @intJobRunLogID ,
 @intTestMode ,
 @intAuditMode ,
 @intTrackChanges
 */

 SET @varStoredProc = 'sp_BATL_JobLogic_Standard_SmartBen_VOB_Import'

 Begin Try
  /*************************************************************************
  For full files, include terms by clearing the error code that is set in
  sp_DataIO_Move_VolDM_to_DataIO_Policy_Change
  *************************************************************************/
  SET @varLogMsg = 'Include Terms for Full Files'

  EXEC sp_mapGetDBRegValue @intClientID,
  @intJobID,
  'VBChangesOnly',
  @varChangesOnly OUTPUT

  IF (@varChangesOnly = '0')
  BEGIN
   UPDATE D
   SET mapErrorCode = NULL
   FROM DataIOCaseCustomizationChange D
   WHERE D.mapJobID = @intJobID
   AND D.mapErrorCode = 98
   AND D.ChangeCode_PolicyLevel = 'D'
  END

  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

  /*************************************************************************
  Get Use Change View Flag
  *************************************************************************/
  SET @varLogMsg = 'Get Use Change View Flag'

  EXEC sp_mapGetDBRegValue @intClientID,
        @intJobID,
        'VBUseChangeView',
        @VBUseChangeView OUTPUT

  Set @VBUseChangeView = IsNull (@VBUseChangeView,1)

  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

  /*************************************************************************
  Dynamic Mapping
  *************************************************************************/
  SET @varLogMsg = 'Dynamic Mapping'

  if @VBUseChangeView = '1'
  Begin
   EXEC sp_br_DataIO_DynamicMapping @intClientID,
   @intJobID,
   @intSystemID,
   @intJobRunLogID,
   2
   SET @varLogMsg = 'Dynamic Mapping - Change File'
  End
  Else
  Begin
   EXEC sp_br_DataIO_DynamicMapping @intClientID,
   @intJobID,
   @intSystemID,
   @intJobRunLogID,
   3
   SET @varLogMsg = 'Dynamic Mapping - Current File'
  End

  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

  /*************************************************************************
  Custom Mapping
  *************************************************************************/
  SET @varLogMsg = 'Custom Mapping'
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

  /******************************************************************
  Create Temp Table
  *******************************************************************/
  Set @varLogMsg = 'Create Temp Table'

  Select Distinct
   D.KeyField1,
   DC.SourceProductID,
   Case DC.BillFrequencyCode
    When 'ANUAL' Then 1 * DC.BillPremiumAmount_SSNProductLevel
    When 'BIWKY' Then 26 * DC.BillPremiumAmount_SSNProductLevel
    When 'MONTH' Then 12 * DC.BillPremiumAmount_SSNProductLevel
    When 'QTR' Then 4 * DC.BillPremiumAmount_SSNProductLevel
    When 'SEMIANUAL'Then 2 * DC.BillPremiumAmount_SSNProductLevel
    When 'SEMIMONTH'Then 24 * DC.BillPremiumAmount_SSNProductLevel
    When 'THRTN' Then 4 * DC.BillPremiumAmount_SSNProductLevel
    When 'WEEK' Then 52 * DC.BillPremiumAmount_SSNProductLevel
   End As Amt,
   Convert (VarChar,Case
         When DC.ChangeCode_SSNProductLevel = 'N' Then Eff.PolicyEffectiveDate
         When DC.ChangeCode_SSNProductLevel = 'D' Then GetDate()
         When DC.ChangeCode_SSNProductLevel = 'C' Then GetDate()   -- QC# 197025: Global Date Issue for SmartBen Client
         When PolicyChangeCode In ('S','P','E','V','G','PI','BI','N','C','O','Z','Z1','Z2') Then GetDate()
         Else Eff.PolicyEffectiveDate
        End, 101) As EffectiveDate
  Into #TmpDIO
  From DataIOGenericVBBilling D
  Inner Join DataIOCaseCustomizationChange DC
   On DC.mapJobId = D.mapJobId
   And DC.TaxPayerId = D.KeyField1
  Left Outer Join (Select TaxPayerId, SourceProductId, Max (OriginalPolicyEffectiveDate) As PolicyEffectiveDate
      From DataIOCaseCustomizationChange
      Where mapJobId = @intJobID
      Group By TaxPayerId, SourceProductId) Eff
      On Eff.TaxPayerId = DC.TaxPayerID
      And Eff.SourceProductID = DC.SourceProductID
  Where D.mapJobID = @intJobID
   And D.mapErrorCode IS NULL
   And D.mapDirectionFlag = 0
   And @VBUseChangeView = 1

  Union All

  Select Distinct
   D.KeyField1,
   DC.SourceProductID,
   Case DC.BillFrequencyCode
    When 'ANUAL' Then 1 * DC.BillPremiumAmount_SSNProductLevel
    When 'BIWKY' Then 26 * DC.BillPremiumAmount_SSNProductLevel
    When 'MONTH' Then 12 * DC.BillPremiumAmount_SSNProductLevel
    When 'QTR' Then 4 * DC.BillPremiumAmount_SSNProductLevel
    When 'SEMIANUAL'Then 2 * DC.BillPremiumAmount_SSNProductLevel
    When 'SEMIMONTH'Then 24 * DC.BillPremiumAmount_SSNProductLevel
    When 'THRTN' Then 4 * DC.BillPremiumAmount_SSNProductLevel
    When 'WEEK' Then 52 * DC.BillPremiumAmount_SSNProductLevel
   End As Amt,
   Convert (VarChar,Case
        When DC.TerminationEffectiveDate Is Not Null Then GetDate()
        Else Eff.PolicyEffectiveDate
        End, 101) As EffectiveDate
  From DataIOGenericVBBilling D
  Inner Join DataIOPolicyCurrent DC
   On DC.mapJobId = D.mapJobId
   And DC.TaxPayerId = D.KeyField1
  Left Outer Join (Select TaxPayerId, SourceProductId, Max (OriginalPolicyEffectiveDate) As PolicyEffectiveDate
      From DataIOPolicyCurrent
      Where mapJobId = @intJobID
      Group By TaxPayerId, SourceProductId) Eff
      On Eff.TaxPayerId = DC.TaxPayerID
      And Eff.SourceProductID = DC.SourceProductID
  Where D.mapJobID = @intJobID
   And D.mapErrorCode IS NULL
   And D.mapDirectionFlag = 0
   And @VBUseChangeView = 0

  Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@@RowCount)
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

  /*************************************************************************
  Update Whole Life Premium and Date
  *************************************************************************/
  Set @varLogMsg = 'Update Whole Life Amount and Date'

  Update D
   Set D.Field3 = DC.Amt,
   D.Field16 = DC.EffectiveDate
  From DataIOGenericVBBilling D
  Inner Join #TmpDIO DC
   On DC.KeyField1 = D.KeyField1
   And DC.SourceProductID = 'WL'
  Where D.mapJobID = @intJobID
   And D.mapErrorCode IS NULL
   And D.mapDirectionFlag = 0

  Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@@RowCount)
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

  /*************************************************************************
  Update Universal Life Premium and Date
  *************************************************************************/
  Set @varLogMsg = 'Update Universal Life Premium and Date'

  Update D
   Set D.Field4 = DC.Amt,
   D.Field17 = DC.EffectiveDate
  From DataIOGenericVBBilling D
  Inner Join #TmpDIO DC
   On DC.KeyField1 = D.KeyField1
   And DC.SourceProductID = 'UL'
  Where D.mapJobID = @intJobID
   And D.mapErrorCode IS NULL
   And D.mapDirectionFlag = 0

  Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@@RowCount)
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

  /*************************************************************************

  *************************************************************************/
  Set @varLogMsg = 'Update Term Life Premium and Date'

  Update D
   Set D.Field5 = DC.Amt,
   D.Field18 = DC.EffectiveDate
  From DataIOGenericVBBilling D
  Inner Join #TmpDIO DC
   On DC.KeyField1 = D.KeyField1
   And DC.SourceProductID = 'TERM'
  Where D.mapJobID = @intJobID
   And D.mapErrorCode IS NULL
   And D.mapDirectionFlag = 0

  Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@@RowCount)
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

  /*************************************************************************
  Update Disability Premium and Date
  *************************************************************************/
  Set @varLogMsg = 'Update Disability Premium and Date'

  Update D
   Set D.Field6 = DC.Amt,
   D.Field19 = DC.EffectiveDate
  From DataIOGenericVBBilling D
  Inner Join #TmpDIO DC
   On DC.KeyField1 = D.KeyField1
   And DC.SourceProductID In ('DISAB','ISTD')
  Where D.mapJobID = @intJobID
   And D.mapErrorCode IS NULL
   And D.mapDirectionFlag = 0

  Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@@RowCount)
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

  /*************************************************************************
  Update Critical Illness Premium and Date
  *************************************************************************/
  Set @varLogMsg = 'Update Critical Illness Premium and Date'

  Update D
   Set D.Field7 = DC.Amt,
   D.Field20 = DC.EffectiveDate
  From DataIOGenericVBBilling D
  Inner Join #TmpDIO DC
   On DC.KeyField1 = D.KeyField1
   And DC.SourceProductID = 'CRITIL'
  Where D.mapJobID = @intJobID
   And D.mapErrorCode IS NULL
   And D.mapDirectionFlag = 0

  Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@@RowCount)
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

  /*************************************************************************
  Update Group Critical Illness Premium and Date
  *************************************************************************/
  Set @varLogMsg = 'Update Group Critical Illness Premium and Date'

  Update D
   Set D.Field8 = DC.Amt,
   D.Field21 = DC.EffectiveDate
  From DataIOGenericVBBilling D
  Inner Join #TmpDIO DC
   On DC.KeyField1 = D.KeyField1
   And DC.SourceProductID = 'GCI'
  Where D.mapJobID = @intJobID
   And D.mapErrorCode IS NULL
   And D.mapDirectionFlag = 0

  Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@@RowCount)
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

  /*************************************************************************
  Update Accident Premium and Date
  *************************************************************************/
  Set @varLogMsg = 'Update Accident Premium and Date'

  Update D
   Set D.Field9 = DC.Amt,
   D.Field22 = DC.EffectiveDate
  From DataIOGenericVBBilling D
  Inner Join #TmpDIO DC
   On DC.KeyField1 = D.KeyField1
   And DC.SourceProductID = 'ACC'
  Where D.mapJobID = @intJobID
   And D.mapErrorCode IS NULL
   And D.mapDirectionFlag = 0

  Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@@RowCount)
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

  /*************************************************************************
  Update Group Accident Premium and Date
  *************************************************************************/
  Set @varLogMsg = 'Update Group Accident Premium and Date'

  Update D
   Set D.Field10 = DC.Amt,
   D.Field23 = DC.EffectiveDate
  From DataIOGenericVBBilling D
  Inner Join #TmpDIO DC
   On DC.KeyField1 = D.KeyField1
   And DC.SourceProductID = 'GACC'
  Where D.mapJobID = @intJobID
   And D.mapErrorCode IS NULL
   And D.mapDirectionFlag = 0

  Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@@RowCount)
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

  /*************************************************************************
  Update Hospital Indemnity Premium and Date
  *************************************************************************/
  Set @varLogMsg = 'Update Hospital Indemnity Premium and Date'

  Update D
   Set D.Field11 = DC.Amt,
   D.Field24 = DC.EffectiveDate
  From DataIOGenericVBBilling D
  Inner Join #TmpDIO DC
   On DC.KeyField1 = D.KeyField1
   And DC.SourceProductID = 'HOSP'
  Where D.mapJobID = @intJobID
   And D.mapErrorCode IS NULL
   And D.mapDirectionFlag = 0

  Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@@RowCount)
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

  /*************************************************************************
  Update Group Hospital Indemnity Premium and Date
  *************************************************************************/
  Set @varLogMsg = 'Update Group Hospital Indemnity Premium and Date'

  Update D
   Set D.Field12 = DC.Amt,
   D.Field25 = DC.EffectiveDate
  From DataIOGenericVBBilling D
  Inner Join #TmpDIO DC
   On DC.KeyField1 = D.KeyField1
   And DC.SourceProductID = 'GHI'
  Where D.mapJobID = @intJobID
   And D.mapErrorCode IS NULL
   And D.mapDirectionFlag = 0

  Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@@RowCount)
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

  /*************************************************************************
  Update Cancer Premium and Date
  *************************************************************************/
  Set @varLogMsg = 'Update Cancer Premium and Date'

  Update D
   Set D.Field13 = DC.Amt,
   D.Field26 = DC.EffectiveDate
  From DataIOGenericVBBilling D
  Inner Join #TmpDIO DC
   On DC.KeyField1 = D.KeyField1
   And DC.SourceProductID = 'CANCER'
  Where D.mapJobID = @intJobID
   And D.mapErrorCode IS NULL
   And D.mapDirectionFlag = 0

  Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@@RowCount)
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

  /*************************************************************************
  Update Other Premium and Date
  *************************************************************************/
  Set @varLogMsg = 'Update Other Premium and Date'

  Update D
   Set D.Field14 = DC.Amt,
   D.Field27 = DC.EffectiveDate
  From DataIOGenericVBBilling D
  Inner Join #TmpDIO DC
   On DC.KeyField1 = D.KeyField1
   And DC.SourceProductID Not In('WL','UL','TERM','DISAB','ISTD','CRITIL','GCI','ACC','GACC','HOSP','GHI','CANCER')
  Where D.mapJobID = @intJobID
   And D.mapErrorCode IS NULL
   And D.mapDirectionFlag = 0

  Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@@RowCount)
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

 End Try

 Begin Catch
 --Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



  -- Store the Error Message in the var
  Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar)

  --This will Raise the Error with the SP Name :: Error Message Set Above
  Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

  /*************************************************************************
  Log Error and Conclude Job Logging to mapDataProcessorMonitor *************************************************************************/
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0


  RaisError (@varMessage, 16, 1)

 End Catch
End

go
dba.stagetodbo
go
