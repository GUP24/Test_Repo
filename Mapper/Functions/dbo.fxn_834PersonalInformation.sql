/****** Object:  UserDefinedFunction [dbo].[fxn_834PersonalInformation]    Script Date: 02/04/2011 15:20:56 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

--EXEC	dba.UDFStageToDBO
--drop FUNCTION [dbo].[fxn_834PersonalInformation]

CREATE FUNCTION [dbo].[fxn_834PersonalInformation]
(	
	@mapJobsId INT
)
RETURNS TABLE
AS
RETURN
(
SELECT
SUBSTRING(DMG.DMG02_Date_Time_Period, 5, 2) + '/' + SUBSTRING(DMG.DMG02_Date_Time_Period, 7, 2) + '/' + SUBSTRING(DMG.DMG02_Date_Time_Period, 1, 4) AS [DateOfBirth],
DMG.DMG03_Gender_Code AS [Gender],
DMG.DMG04_Marital_Status_Code AS [MaritalStatus],
INS.EmployeeID,
NM1_Personal.NM109_ID_Code AS [SSN],
NM1_Personal.NM105_Name_Middle AS [MiddleName],
NM1_Personal.NM104_Name_First AS [FirstName],
NM1_Personal.NM103_Name_Last_Org_Name AS [LastName],
SUBSTRING(N3_Personal.N301_Address_Information,1,50) AS [AddressLine1],
SUBSTRING(N3_Personal.N302_Address_Information,1,50) AS [AddressLine2],
N3_Work.N301_Address_Information AS [WorkAddressLine1],
N3_Work.N302_Address_Information AS [WorkAddressLine2],
N4_Personal.N401_City_Name AS [EmployeeCity],
N4_Personal.N402_State_Or_Prov_Code AS [EmployeeState],
N4_Personal.N403_Postal_Code AS [EmployeeZipCode],
N4_Personal.N404_Country_Code AS [EmployeeCountryCode],
N4_Work.N401_City_Name AS [WorkCity],
N4_Work.N404_Country_Code AS [WorkCountryCode],
N4_Work.N402_State_Or_Prov_Code AS [WorkState],
N4_Work.N403_Postal_Code AS [WorkZipCode],
SUBSTRING(DTP_OrigHireDate.DTP03_Date_Time_Period, 5, 2) + '/' + SUBSTRING(DTP_OrigHireDate.DTP03_Date_Time_Period, 7, 2) + '/' + SUBSTRING(DTP_OrigHireDate.DTP03_Date_Time_Period, 1, 4) AS [OriginalHireDate],
SUBSTRING(DTP_LatestHireDate.DTP03_Date_Time_Period, 5, 2) + '/' + SUBSTRING(DTP_LatestHireDate.DTP03_Date_Time_Period, 7, 2) + '/' + SUBSTRING(DTP_LatestHireDate.DTP03_Date_Time_Period, 1, 4) AS [LatestHireDate],
SUBSTRING(DTP_LastSalary.DTP03_Date_Time_Period, 5, 2) + '/' + SUBSTRING(DTP_LastSalary.DTP03_Date_Time_Period, 7, 2) + '/' + SUBSTRING(DTP_LastSalary.DTP03_Date_Time_Period, 1, 4) AS [LastSalaryChange],
[dbo].[CalcCorrectAge] (Cast(DTP_LatestHireDate.DTP03_Date_Time_Period  as DATETIME), GetDate()) as [YearsOfService],
INS.mapJobsID,
REF_JobTitle.REF02_Reference_Ident AS [Occupation],
REF_EEClockNumber.REF02_Reference_Ident AS [EmployeeClockNumber],
PER_Personal.PER04_Comm_Number AS [EmployeeHomePhone],
PER_Work.PER04_Comm_Number AS [EmployeeEmailAddress],
PER_Work.PER06_Comm_Number AS [EmployeeWorkPhone],
ICM.ICM01_Frequency_Code as [PayFrequency],
ICM.ICM02_Monetary_Amount as [PayAmount],
ICM.ICM03_Quantity as [WeeklyHoursWorked],
EC.EC_01_Pay_Type as [PayType],
EC.EC_06_Grade_Level as [GradeLevel],
RIGHT(REF_Department.REF02_Reference_Ident,LEN(REF_Department.REF02_Reference_Ident)-CHARINDEX('-',REF_Department.REF02_Reference_Ident)) AS [BranchCode],
SUBSTRING(DTP_STDStartDate.DTP03_Date_Time_Period, 5, 2) + '/' + SUBSTRING(DTP_STDStartDate.DTP03_Date_Time_Period, 7, 2) + '/' + SUBSTRING(DTP_STDStartDate.DTP03_Date_Time_Period, 1, 4) AS [STDStartDate],
SUBSTRING(DTP_LTDStartDate.DTP03_Date_Time_Period, 5, 2) + '/' + SUBSTRING(DTP_LTDStartDate.DTP03_Date_Time_Period, 7, 2) + '/' + SUBSTRING(DTP_LTDStartDate.DTP03_Date_Time_Period, 1, 4) AS [LTDStartDate],
SUBSTRING(DTP_STDEndDate.DTP03_Date_Time_Period, 5, 2) + '/' + SUBSTRING(DTP_STDEndDate.DTP03_Date_Time_Period, 7, 2) + '/' + SUBSTRING(DTP_STDEndDate.DTP03_Date_Time_Period, 1, 4) AS [STDEndDate],
SUBSTRING(DTP_LTDEndDate.DTP03_Date_Time_Period, 5, 2) + '/' + SUBSTRING(DTP_LTDEndDate.DTP03_Date_Time_Period, 7, 2) + '/' + SUBSTRING(DTP_LTDEndDate.DTP03_Date_Time_Period, 1, 4) AS [LTDEndDate],
NULL AS [AbsencePercent],
CASE
WHEN SUBSTRING(DTP_STDStartDate.DTP03_Date_Time_Period, 5, 2) IS NOT NULL THEN 1
ELSE 0
END
AS [STDExists],
CASE
WHEN SUBSTRING(DTP_LTDStartDate.DTP03_Date_Time_Period, 5, 2) IS NOT NULL THEN 1
ELSE 0
END
AS [LTDExists],
REF_MgrEmail.REF02_Reference_Ident + '@cummins.com' AS [ManagerEmail]

FROM
dbo.DataIn834REF AS REF_EEClockNumber
LEFT OUTER JOIN  dbo.DataIn834INS as INS ON INS.RecordID =REF_EEClockNumber.ParentRecordID AND INS.mapJobsId =REF_EEClockNumber.mapJobsId AND REF_EEClockNumber.REF01_Reference_Ident_Qual = '28'
LEFT OUTER JOIN  dbo.DataIn834DTP AS DTP_LastSalary ON INS.RecordID = DTP_LastSalary.ParentRecordID  AND INS.mapJobsId =DTP_LastSalary.mapJobsId AND DTP_LastSalary.DTP01_Date_Time_Qualifier = '556'
LEFT OUTER JOIN  dbo.DataIn834DTP AS DTP_OrigHireDate ON INS.RecordID = DTP_OrigHireDate.ParentRecordID AND INS.mapJobsId =DTP_OrigHireDate.mapJobsId AND DTP_OrigHireDate.DTP01_Date_Time_Qualifier = '285'
LEFT OUTER JOIN  dbo.DataIn834DTP AS DTP_LatestHireDate ON INS.RecordID = DTP_LatestHireDate.ParentRecordID AND INS.mapJobsId =DTP_LatestHireDate.mapJobsId AND DTP_LatestHireDate.DTP01_Date_Time_Qualifier = '336'
LEFT OUTER JOIN  dbo.DataIn834REF AS REF_JobTitle ON INS.RecordID = REF_JobTitle.ParentRecordID AND INS.mapJobsId =REF_JobTitle.mapJobsId  AND REF_JobTitle.REF01_Reference_Ident_Qual = 'ZZ'
LEFT OUTER JOIN  dbo.DataIn834REF AS REF_MgrEmail ON INS.RecordID = REF_MgrEmail.ParentRecordID AND INS.mapJobsId =REF_MgrEmail.mapJobsId  AND REF_MgrEmail.REF01_Reference_Ident_Qual = 'A6'
LEFT OUTER JOIN  dbo.DataIn834N4  AS N4_Personal ON INS.RecordID = N4_Personal.ParentRecordID AND INS.mapJobsId =N4_Personal.mapJobsId AND N4_Personal.RecordId = (SELECT MIN(RecordId) FROM DataIn834N4 WHERE mapJobsID = @mapJobsId AND ParentRecordId = INS.RecordID)
LEFT OUTER JOIN  dbo.DataIn834N4  AS N4_Work ON INS.RecordID = N4_Work.ParentRecordID AND INS.mapJobsId =N4_Work.mapJobsId AND N4_Work.RecordId = (SELECT MAX(RecordId) FROM DataIn834N4 WHERE mapJobsID = @mapJobsId AND ParentRecordId = INS.RecordID)
LEFT OUTER JOIN  dbo.DataIn834NM1 AS NM1_Personal ON INS.RecordID = NM1_Personal.ParentRecordID AND INS.mapJobsId =NM1_Personal.mapJobsId AND NM1_Personal.NM101_Entity_Id_Code='IL'
LEFT OUTER JOIN  dbo.DataIn834DMG AS DMG ON INS.RecordID = DMG.ParentRecordID AND INS.mapJobsId =DMG.mapJobsId
LEFT OUTER JOIN  dbo.DataIn834N3  AS N3_Personal ON INS.RecordID = N3_Personal.ParentRecordID AND INS.mapJobsId =N3_Personal.mapJobsId AND N3_Personal.RecordId = (SELECT MIN(RecordId) FROM DataIn834N3 WHERE mapJobsID = @mapJobsId AND ParentRecordId = INS.RecordID)
LEFT OUTER JOIN  dbo.DataIn834N3  AS N3_Work ON INS.RecordID = N3_Work.ParentRecordID AND INS.mapJobsId =N3_Work.mapJobsId AND N3_Work.RecordId = (SELECT MAX(RecordId) FROM DataIn834N3 WHERE mapJobsID = @mapJobsId AND ParentRecordId = INS.RecordID)
LEFT OUTER JOIN  dbo.DataIn834PER AS PER_Personal ON INS.RecordID = PER_Personal.ParentRecordID AND INS.mapJobsId =PER_Personal.mapJobsId AND PER_Personal.PER03_Comm_Number_Qual = 'HP'
LEFT OUTER JOIN  dbo.DataIn834PER AS PER_Work ON INS.RecordID = PER_Work.ParentRecordID AND INS.mapJobsId =PER_Work.mapJobsId AND PER_Work.PER03_Comm_Number_Qual = 'EM'
LEFT OUTER JOIN  dbo.DataIn834ICM AS ICM ON INS.RecordID = ICM.ParentRecordID AND INS.mapJobsId =ICM.mapJobsId
LEFT OUTER JOIN  dbo.DataIn834EC  AS EC ON INS.RecordID = EC.ParentRecordID AND INS.mapJobsId =EC.mapJobsId
LEFT OUTER JOIN  dbo.DataIn834REF AS REF_Department ON INS.RecordID = REF_Department.ParentRecordID AND INS.mapJobsId =REF_Department.mapJobsId  AND REF_Department.REF01_Reference_Ident_Qual = 'DX'
LEFT OUTER JOIN  dbo.DataIn834HD  AS HD_STD ON INS.RecordID = HD_STD.ParentRecordID AND INS.mapJobsId =EC.mapJobsId AND HD_STD.HD03_Insurance_Line_Code='STD'
LEFT OUTER JOIN  dbo.DataIn834HD  AS HD_LTD ON INS.RecordID = HD_LTD.ParentRecordID AND INS.mapJobsId =EC.mapJobsId AND HD_LTD.HD03_Insurance_Line_Code='LTD'
LEFT OUTER JOIN  dbo.DataIn834DTP AS DTP_STDStartDate ON HD_STD.RecordID = DTP_STDStartDate.ParentRecordID AND INS.mapJobsId =DTP_STDStartDate.mapJobsId AND DTP_STDStartDate.DTP01_Date_Time_Qualifier = '348'
LEFT OUTER JOIN  dbo.DataIn834DTP AS DTP_LTDStartDate ON HD_LTD.RecordID = DTP_LTDStartDate.ParentRecordID AND INS.mapJobsId =DTP_LTDStartDate.mapJobsId AND DTP_LTDStartDate.DTP01_Date_Time_Qualifier = '348'
LEFT OUTER JOIN  dbo.DataIn834DTP AS DTP_STDEndDate ON HD_STD.RecordID = DTP_STDEndDate.ParentRecordID AND INS.mapJobsId =DTP_STDEndDate.mapJobsId AND DTP_STDEndDate.DTP01_Date_Time_Qualifier = '349'
LEFT OUTER JOIN  dbo.DataIn834DTP AS DTP_LTDEndDate ON HD_LTD.RecordID = DTP_LTDEndDate.ParentRecordID AND INS.mapJobsId =DTP_LTDEndDate.mapJobsId AND DTP_LTDEndDate.DTP01_Date_Time_Qualifier = '349'
WHERE
INS.mapJobsID=@mapJobsId
)
