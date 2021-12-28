CREATE PROCEDURE stage.sp_CustomTrackChange_bSwift_AthensClarkeCounty_P01 
      ( 
       @intClientID  as int, 
       @intJobID  as int, 
       @intJobRunLogID  as int, 
       @intTestMode  as int, 
       @intAuditMode    as int, 
       @intTrackChanges as int 
      ) 
 
AS 
 
/****************************************************************** 
Purpose : This proc will run job-specific Track Change Logic for Athens-Clarke P01 Payroll File 
 
Returns :   None 
 
Authors : Gaye Finn  2013-05-17 
 
History :   Bobby Viall  2013-07-18 
    Updated logic per latest ISD 
 
   P Killalea 2013-08-29 
 Updated logic per latest ISD 
 
   P Killalea 2013-09-18 
 Removed "Update Start Date and End Dates for Terms" 
 
   Richard W. Collins  10-June-2014
   QC #192655 - Modified Join to tighten between DataIOGeneric and DataIOMemberCoverage
                on PlanIDs for New Hire/Re-hire coverage begin date logic
              - Added AE Logic to remove termination records (including future terminations)
                except for FSA (fs) records

	Sean Macklin		26-Jun-2015
	QC# 203264	- Added chsv to 'Update Action Codes - BenefitID change'
	
	Richard Collins     01-Jul-2015
	QC# 203264 - Added logic to extend error out logic for 99
	             on FS product (last year this was excluded)
Notes : 
 
*******************************************************************/ 
 
DECLARE @varStoredProc   varchar(200) 
DECLARE @varLogMsg    varchar(500) 
DECLARE @vcRegValue    varchar(255) 
DECLARE @varSPName  varchar(200) 
DECLARE @varMessage  varchar(200) 
DECLARE @iRowCount INT 
 
/* 
 DECLARE @intClientID  int 
 DECLARE @intJobID   int 
 DECLARE @intJobRunLogID  int 
 DECLARE @intTestMode  int 
 DECLARE @intAuditMode  int 
 DECLARE @intTrackChanges int 
 
 SET  @intClientID  = 7003 
 SET  @intJobID    = 1524 
 SET  @intJobRunLogID  = -1 
 SET  @intTestMode   = 0 
 SET  @intAuditMode  = 0 
 SET  @intTrackChanges = 0 
*/ 
 
BEGIN TRY 
 SET @varStoredProc = 'sp_CustomTrackChange_bSwift_AthensClarkeCounty_P01' 
 
 SET @varLogMsg = 'Determine AE' 
 
 DECLARE @bAE BIT = 0 
 
 EXEC sp_mapGetDBRegValue @intClientID, 
        @intJobID, 
        'AE', 
        @vcRegValue OUTPUT 
 
 IF ISNULL(@vcRegValue,0)=1 
  BEGIN 
   SET @bAE=1 
  END 
 
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
    SET @varLogMsg = 'Remove N records where the Plan ID has changed' 

	UPDATE DI 
		SET  mapActionCode  = Case When IsNull (DI.Field4,'') = IsNull (ADI.Field4,'')
									And IsNull (DI.Field5,'') = IsNull (ADI.Field5,'')
									And IsNull (DI.Field6,'') = IsNull (ADI.Field6,'') Then Null
								   Else 'C'
							  End
	FROM DataIOGenericBSwift DI 
	INNER JOIN ArchiveDataIOGenericBSwift ADI
		On	ADI.mapJobID = DI.mapJobID
		And ADI.KeyField1 = DI.KeyField1
		And ADI.KeyField2 = DI.KeyField2
		And ADI.KeyField3 <> DI.KeyField3
		And ADI.Field3 = DI.Field3
		And ADI.mapRecordType = DI.mapRecordType
	WHERE	DI.mapJobID   = @intJobID 
		AND DI.mapRecordType = 'E'
		AND DI.mapErrorCode IS NULL 
		AND DI.mapActionCode = 'N'
 
    SET @iRowCount = @@ROWCOUNT 
    SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')' 
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	
 --QC #192655 - MODS END AE LOGIC TO REMOVE TERMS
 
	SET @varLogMsg = 'Error out Terms where only the PlanID has changed' 

	UPDATE D
	SET  mapErrorCode = '205' 
	FROM DataIOGenericBSwift D
	Inner Join DataIOGenericBSwift D2
	On D2.mapJobID = D.mapJobID
		And D2.KeyField1 = D.KeyField1
		And D2.KeyField2 = D.KeyField2
		And D2.KeyField3 <> D.KeyField3
		And D2.Field3 = D.Field3
	WHERE D.mapJobID  = @intJobID 
	And D.Field3 in ('chs', 'chsv', 'pos','posc')
	AND D.mapErrorCode IS NULL 
	And D.mapActionCode = 'T'
 
	SET @iRowCount = @@ROWCOUNT 
	SET @varLogMsg = @varLogMsg + ' - Rows Affected:' + CAST(@iRowCount AS VARCHAR)
 
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 SET @varLogMsg = 'Update Action Codes - BenefitID change' 
 -- BenefitID change: all records get sent whether the change is for the DE or the EE 
 
 UPDATE D1 
 SET  mapActionCode  = 'DC' 
 FROM DataIOGenericBSwift D1    -- DEs and EEs 
 INNER JOIN DataIOGenericBSwift D2   -- DEs and EEs with changes 
  ON D2.mapJobID   = D1.mapJobID 
  AND D2.KeyField1  = D1.KeyField1 
  AND D2.Field3  = D1.Field3 
  AND D2.mapErrorCode IS NULL 
  AND D2.mapActionCode IS NOT NULL 
  AND D1.mapActionCode IS NULL 
  AND D2.Field3  IN ('pos','posc','chs','chsv','dental','vision') 
  AND D1.Field3  NOT IN ('nontob','tier') 
 WHERE D1.mapJobID   = @intJobID  AND D1.mapErrorCode IS NULL 
 
 SET @iRowCount = @@ROWCOUNT 
 SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')' 
 
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/* 
 SET @varLogMsg = 'Update Action Codes - VLTD change' 
 -- VLTD change (term): only send the EE VLTD record if no other changes occur 
 
 UPDATE ME 
 SET  mapErrorCode  = '200' 
 FROM DataIOGenericBSwift ME 
 WHERE ME.mapJobID   = @intJobID 
  AND ME.Field3   = 'vltd' 
  AND ME.mapActionCode NOT IN ('N','T') 
 
 SET @iRowCount = @@ROWCOUNT 
 SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')' 
 
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
*/ 
 
/* 
 SET @varLogMsg = 'Remove nontob records where employee has TobaccoUserFlag set' 

 UPDATE DI 
 SET  mapErrorCode  = '96' 
 FROM DataIOGenericBSwift DI 
  INNER JOIN DataIOMemberAdditionalInfo MA 
 ON MA.MemberID = DI.KeyField2 AND MA.mapJobID = DI.mapJobID AND MA.mapErrorCode IS NULL 
 WHERE DI.mapJobID   = @intJobID 
  AND DI.mapErrorCode IS NULL 
  AND MA.TobaccoUserFlag = '1' 
  And DI.Field3 = 'nontob'
*/

 SET @varLogMsg = 'Remove "N" nontob new records'

 UPDATE DI 
	 SET  mapErrorCode  = '95'
 FROM DataIOGenericBSwift DI 
 WHERE DI.mapJobID   = @intJobID 
  AND DI.mapErrorCode IS NULL 
  AND DI.mapActionCode = 'N'
  And DI.Field4 = 'N'
  And DI.Field3 = 'nontob' 

 SET @iRowCount = @@ROWCOUNT 
 SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')' 
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

 SET @varLogMsg = 'Remove nontob change records where field4 has not changed'

 UPDATE DI 
	 SET  mapErrorCode  = '96'
 FROM DataIOGenericBSwift DI 
 INNER JOIN ArchiveDataIOGenericBSwift ADI
	On ADI.mapJobID = DI.mapJobID
	And ADI.KeyField1 = DI.KeyField1
	And ADI.KeyField2 = DI.KeyField2
	And ADI.KeyField3 = DI.KeyField3
	AND ADI.mapRecordType = DI.mapRecordType
 WHERE DI.mapJobID   = @intJobID 
  AND DI.mapRecordType = 'E'
  AND DI.mapErrorCode IS NULL 
  AND DI.mapActionCode = 'C'
  And ADI.Field4 = DI.Field4
  And DI.Field3 = 'nontob' 

 SET @iRowCount = @@ROWCOUNT 
 SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')' 
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

 SET @varLogMsg = 'Remove nontob non new records'

 UPDATE DI 
	 SET  mapErrorCode  = '96'
 FROM DataIOGenericBSwift DI 
 WHERE DI.mapJobID   = @intJobID 
  AND DI.mapRecordType = 'E'
  AND DI.mapErrorCode IS NULL 
  AND DI.mapActionCode In ('C','T')
  And DI.Field3 = 'nontob' 
  And DI.Field4 = 'Y' 

 SET @iRowCount = @@ROWCOUNT 
 SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')' 
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

 
 SET @varLogMsg = 'Update Coverage End Date/Emp Subject for EE Terms' 
 
 UPDATE DataIOGenericBSwift 
 SET  Field4   = 'N' 
 WHERE mapJobID  = @intJobID 
  AND mapRecordType = 'E' 
  AND mapActionCode = 'T' 
  AND Field3   NOT IN ('tier','nontob') 
  AND mapErrorCode IS NULL 
 
 SET @iRowCount = @@ROWCOUNT 
 SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')' 
 
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
 SET @varLogMsg = 'Update Emp Subject for DEP Terms' 
 
 UPDATE D 
 SET  Field14 = 'N', 
   Field15 = 'N', 
   Field16 = 'N' 
 FROM DataIOGenericBSwift D 
 WHERE D.mapJobID  = @intJobID 
  AND D.mapActionCode = 'T' 
  AND D.mapRecordType = 'D' 
 
 SET @iRowCount = @@ROWCOUNT 
 SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')' 
 
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
 SET @varLogMsg = 'Only Include Tier Codes for New Hires' 
 
 If (@bAE = 0) 
  BEGIN 
   UPDATE D 
   SET  mapErrorCode = '201' 
   FROM DataIOGenericBSwift D 
   INNER JOIN DataIOGenericBSwift D2 
    ON D2.mapJobID  = D.mapJobID 
    AND D2.KeyField1 = D.KeyField1 
    AND ISNULL(D2.mapActionCode,'C') <> 'N' 
   WHERE D.mapJobID  = @intJobID 
    AND D.Field3  = 'tier' 
    AND D.Field4  = 'Y' 
  END 
 
 SET @iRowCount = @@ROWCOUNT 
 SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')' 
 
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
 SET @varLogMsg = 'Remove NonTob records for termed EEs' 
 
 UPDATE D1 
 SET  mapErrorCode  = '202' 
 FROM DataIOGenericBSwift D1 
 INNER JOIN DataIOGenericBSwift D2  -- termed coverages 
  ON D2.mapJobID   = D1.mapJobID 
  AND D2.KeyField2  = D1.KeyField2 
  AND D2.mapRecordType = 'E' 
  AND D2.mapActionCode = 'T' 
 LEFT JOIN DataIOGenericBSwift D3  -- non-termed coverages 
  ON D3.mapJobID   = D1.mapJobID 
  AND D3.KeyField2  = D1.KeyField2 
  AND D3.mapRecordType = 'E' 
  AND ISNULL(D3.mapActionCode,'C') <> 'T' 
 WHERE D1.mapJobID   = 2983--@intJobID 
  AND D1.Field3   = 'nontob' 
  AND D1.mapRecordType = 'E' 
  AND D3.KeyField2  IS NULL 
 
 SET @iRowCount = @@ROWCOUNT 
 SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')' 
 
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
 /************************* 
  AE-specific logic 
 *************************/ 
 SET @varLogMsg = 'AE-specific logic: Do not send NonTob - N records' 
 
 IF (@bAE = 1) 
  BEGIN 

 SET @varLogMsg = 'Remove Term nontob records' 
 
 UPDATE ME 
 SET  mapErrorCode  = '97' 
From DataIOGenericBSwift ME 
 WHERE ME.mapJobID   = @intJobID 
  AND ME.Field3   = 'nontob' 
  AND (ME.mapActionCode = 'T' or ME.Field4 = 'N' or Field6 Is Not Null)

 SET @iRowCount = @@ROWCOUNT 
 SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')' 
 
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


   UPDATE DataIOGenericBSwift 
   SET  mapErrorCode = '301' 
   FROM DataIOGenericBSwift 
   WHERE mapJobID  = @intJobID 
    AND Field3   = 'nontob' 
    AND Field4   = 'N' 
    AND mapErrorCode IS NULL 
  END 
 
 SET @iRowCount = @@ROWCOUNT 
 SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')' 
 
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
 SET @varLogMsg = 'AE-specific logic: Do not send Tier - N records' 
 
 IF (@bAE = 1) 
  BEGIN 
   UPDATE DataIOGenericBSwift 
   SET  mapErrorCode = '302' 
   FROM DataIOGenericBSwift 
   WHERE mapJobID  = @intJobID 
    AND Field3   = 'tier' 
    AND Field4   = 'N' 
    AND mapErrorCode IS NULL 
  END 
 
 SET @iRowCount = @@ROWCOUNT 
 SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')' 
 
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
     /*
       QC# 203264 logic change in 2015 to remove exclusion of this logic from FSA (fs) 
 
       Notes from QC (item #2 on July 1, 2015)
 
       2) Term records and active records are being sent for fs. 
 
       For AE, this should only be active records indicated with a Y. 
       For weekly production files, records with a term date other than 06/30/2016 should have a N. 
       Currently, there are some term records that have a Y which should only happen if the term date is 06/30/2016.
    */
 
    SET @varLogMsg = 'AE-specific logic: Error TERMS "E" Records except for FSA records (ErrorCode = 99) added July 2015' 
 
    UPDATE DataIOGenericBSwift 
    SET  mapErrorCode = '99' 
    FROM DataIOGenericBSwift 
    WHERE mapJobID  = @intJobID 
    AND Field1 = 'E'
    AND NOT ISNULL(Field6,'12/31/9999') = '12/31/9999'
    AND Field3 In ('fs','hsa')
    AND Field4 = 'N'
    AND mapErrorCode IS NULL 
 
    SET @iRowCount = @@ROWCOUNT 
    SET @varLogMsg = @varLogMsg + '(ErrorCode= 99 - "E" Records - Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')' 
 
       -- END QC# 203264 
 
    --QC #192655 - MODS BEGIN AE LOGIC TO REMOVE TERMS
 
  IF (@bAE = 1) 
   BEGIN 
 
    SET @varLogMsg = 'Send wlife records with no change added July 2015' 
 
    EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
    UPDATE DataIOGenericBSwift 
    SET  mapActionCode = 'C' 
    FROM DataIOGenericBSwift 
    WHERE mapJobID  = @intJobID 
    AND Field1 = 'E'
    AND Field3 In ('wlife')
    AND mapErrorCode IS NULL 
    And mapActionCode Is Null

    SET @iRowCount = @@ROWCOUNT 
    SET @varLogMsg = @varLogMsg + ' - Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')' 
 
    EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

    SET @varLogMsg = 'AE-specific logic: Error TERMS "E" Records except for FSA (fs) records (ErrorCode = 99)' 
 
    UPDATE DataIOGenericBSwift 
    SET  mapErrorCode = '99' 
    FROM DataIOGenericBSwift 
    WHERE mapJobID  = @intJobID 
    AND Field1 = 'E'
    AND NOT ISNULL(Field6,'12/31/9999') = '12/31/9999'
    AND Field3 != 'fs'
    AND mapErrorCode IS NULL 
 
 
    SET @iRowCount = @@ROWCOUNT 
    SET @varLogMsg = @varLogMsg + '(ErrorCode= 99 - "E" Records - Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')' 
 
    EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
    SET @varLogMsg = 'AE-specific logic: Error TERMS "D" Records except for FSA (fs) records (ErrorCode = 99)' 
 
    UPDATE D 
    SET  mapErrorCode = '99' 
    FROM DataIOGenericBSwift E
	INNER JOIN DataIOGenericBSwift D
	 ON E.mapJobID = D.mapJobID
	 AND E.KeyField1 = D.KeyField1
	 AND E.Field3 = D.Field3
	 AND E.mapRecordType = 'E'
	 AND D.mapRecordType = 'D'
    WHERE  E.mapJobID  = @intJobID 
    AND E.mapErrorCode = '99' 
 
    SET @iRowCount = @@ROWCOUNT 
    SET @varLogMsg = @varLogMsg + '(ErrorCode= 99 - "D" Records - Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')' 
 
    EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
    SET @varLogMsg = 'AE-specific logic: Error TERMS "D" Records without a corresponding "E" Record (ErrorCode = 98)' 
 
    UPDATE DIO
    SET mapErrorCode = '98'
    FROM DataIOGenericBSWIFT DIO
    WHERE mapJobID = @intJobID
    AND mapRecordType = 'D'
    AND DIO.mapActionCode = 'N'
    AND NOT 
        EXISTS 
        (
          SELECT DISTINCT KeyField1, KeyField2
          FROM DataIOGenericBSWIFT
          WHERE mapjobid = @intJobID
          AND mapRecordType = 'E'
          AND KeyField1 = DIO.KeyField1
          AND Field3 = DIO.Field3
          AND Field150 = DIO.Field150
    	)
 
    SET @iRowCount = @@ROWCOUNT 
    SET @varLogMsg = @varLogMsg + '(ErrorCode= 98 - "D" Records - Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')' 
 
    EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
   END 
 
    SET @varLogMsg = 'AE-specific logic: Move Field7 to Field8 for wlife records' 

    UPDATE DIO
    SET Field8 = Field7,
        Field7 = NULL
    FROM DataIOGenericBSWIFT DIO
    WHERE mapJobID = @intJobID
    AND mapRecordType = 'E'
--    AND mapActionCode = 'N'
    AND Field3 = 'wlife'
 
    SET @iRowCount = @@ROWCOUNT 
    SET @varLogMsg = @varLogMsg + '(AE-specific logic: Move Field7 to Field8 for wlife records - Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')' 
 
    EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

 SET @varLogMsg = 'Update Start Date for New/Re-Hires' 
 -- Update Start Date for New/Re-Hires 
 
 UPDATE DI 
 SET  Field5  = CONVERT(VARCHAR(10),MC.CoverageBeginDate,101) 
 FROM DataIOGenericBSwift DI 
 INNER JOIN DataIOMemberCoverage MC 
 ON MC.SubscriberID = DI.KeyField1 AND MC.MemberID = DI.KeyField2 
 AND MC.mapJobID = DI.mapJobID AND MC.mapErrorCode IS NULL 
--QC #192655 - MODS BEGIN FIX JOIN
 AND MC.PlanID = DI.Field150 --(PlanID is stored in Field150 in Dynamic Mapping)
-- QC #192655 - MODS END FIX JOIB
  INNER JOIN DataIOMemberAdditionalInfo MA 
 ON MA.MemberID = DI.KeyField2 AND MA.mapJobID = DI.mapJobID AND MA.mapErrorCode IS NULL 
 WHERE DI.mapJobID   = @intJobID 
  AND DI.mapErrorCode IS NULL 
  AND DI.mapActionCode = 'N' 
  AND DI.mapRecordType = 'E' 
  AND MA.TobaccoUserFlag = '0' 
  AND MC.PlanID   IN (93364,93365,93511,93628,93631,93632) 
 
 SET @iRowCount = @@ROWCOUNT 
 SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')' 
 
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

    SET @varLogMsg = 'Set Coverage End Date to be Last Day of the Month' 
 
	Update ME
		Set ME.Field6 = CONVERT(VARCHAR(10),DATEADD(dd, -DAY(DATEADD(mm, 1, Cast (ME.Field6 As Datetime))), DATEADD(mm, 1, Cast (ME.Field6 As Datetime))),101)
	From DataIOGenericBSwift ME 
	Where ME.mapJobID   = 2983
	  And ME.mapRecordType = 'E'
	  And ME.Field6 Is Not Null
 
    SET @iRowCount = @@ROWCOUNT 
    SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')' 
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
    SET @varLogMsg = 'Mark records with changed amounts as Change records' 

	UPDATE DI 
		SET  mapActionCode  = 'C'
	FROM DataIOGenericBSwift DI 
	INNER JOIN ArchiveDataIOGenericBSwift ADI
		On	ADI.mapJobID = DI.mapJobID
		And ADI.KeyField1 = DI.KeyField1
		And ADI.KeyField2 = DI.KeyField2
		And ADI.KeyField3 = DI.KeyField3
		AND ADI.mapRecordType = DI.mapRecordType
	WHERE	DI.mapJobID   = @intJobID 
		AND DI.mapRecordType = 'E'
		AND DI.mapErrorCode IS NULL 
		AND DI.mapActionCode Is Null
		And (  IsNull (ADI.Field7,0) <> IsNull (DI.Field7,0)
			or IsNull (ADI.Field8,0) <> IsNull (DI.Field8,0))
 
    SET @iRowCount = @@ROWCOUNT 
    SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')' 
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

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
