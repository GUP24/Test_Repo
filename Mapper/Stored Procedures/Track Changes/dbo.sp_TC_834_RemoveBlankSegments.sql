CREATE PROCEDURE stage.sp_TC_834_RemoveBlankSegments
						(
						@intJobsID as int
						)


AS


/******************************************************************
Purpose :	We want to NOT send any segments that are "blank" in that they 
		do not contain any data other than qualifiers, etc.  This
		code will check for NULLs and blanks.

Inputs  :   	JobID
		
Returns :   	None


History:	
		Nathan Johnson		6/10/2004	Created

		Nathan Johnson		7/16/2004	Modified
		Added REF table to list to check.  Also added script to remove any 
		segments that may have gotten added back from TC, but won't be written 
		to the file because they're not active segments anymore.


*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


/************
We definitely want to do this for N3 and N4. 
*************/

UPDATE 	DO 
SET 	IncludeInFile = 77 
FROM 	DataOut834N3 DO
WHERE 	LTRIM(RTRIM(ISNULL(DO.N301_Address_Information, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.N302_Address_Information, ''))) = '' 
AND	DO.IncludeInFile = 1
AND	DO.mapSegmentID in (17, 27, 31, 35, 39, 43)
AND 	DO.mapJobsID = @intJobsID
 
UPDATE 	DO 
SET 	IncludeInFile = 77 
FROM 	DataOut834N4 DO
WHERE 	LTRIM(RTRIM(ISNULL(DO.N401_City_Name, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.N402_State_Or_Prov_Code, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.N403_Postal_Code, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.N404_Country_Code, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.N406_Location_Identifier, ''))) = '' 
AND	DO.IncludeInFile = 1
AND	DO.mapSegmentID in (18, 28, 32, 36, 40, 44, 54)
AND 	DO.mapJobsID = @intJobsID

/************
There "should" already be logic to do this for PER and DTP, but just in case.....
*************/

 
UPDATE 	DO 
SET 	IncludeInFile = 77 
FROM 	DataOut834PER DO
WHERE 	LTRIM(RTRIM(ISNULL(DO.PER02_Name, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.PER04_Comm_Number, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.PER06_Comm_Number, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.PER08_Comm_Number, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.PER09_Contact_Inq_Reference, ''))) = '' 
AND	DO.IncludeInFile = 1
AND	DO.mapSegmentID in (16, 30, 34, 38, 42, 55)
AND 	DO.mapJobsID = @intJobsID
 
UPDATE 	DO 
SET 	IncludeInFile = 77 
FROM 	DataOut834DTP DO
WHERE 	LTRIM(RTRIM(ISNULL(DO.DTP03_Date_Time_Period, ''))) = '' 
AND	DO.IncludeInFile = 1
AND	DO.mapSegmentID in (14, 46, 48, 60)
AND 	DO.mapJobsID = @intJobsID
 

/************
Added REF on 7/16/2004..........
*************/

UPDATE 	DO 
SET 	IncludeInFile = 77 
FROM 	DataOut834REF DO
WHERE 	LTRIM(RTRIM(ISNULL(DO.REF02_Reference_Ident, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.REF03_Description, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.REF04_Reference_Identifier, ''))) = '' 
AND	DO.IncludeInFile = 1
AND	DO.mapSegmentID in (11, 12, 13, 50)  -- Didn't include mapSegmentID=3 because it is REQUIRED.
AND 	DO.mapJobsID = @intJobsID



-- Remove any segments that may have been added back from the Archives that
-- are no longer being sent (change to job configuration in Mapper)
declare @sql varchar(4000),
	@table varchar(255)
declare csr cursor fast_forward for
	select name from sys.objects
	where type = 'u'
	and name like 'DataOut834%'
open csr
fetch next from csr into @table
while @@fetch_status=0
begin
	set @sql = 'UPDATE	DO
			SET	IncludeInFile = 87 
			FROM	' + @table + ' DO
			WHERE	DO.mapJobsID = ' + cast(@intJobsID as varchar) + '
			AND	DO.IncludeInFile = 1 
			AND	DO.mapDMTableID NOT IN
				(
				select mapDMTableID from mapJobsDMTable
				where mapJobsID = ' + cast(@intJobsID as varchar) + '
				)'
	--print @sql
	exec (@sql)
	fetch next from csr into @table
end
close csr
deallocate csr



/* --------------------------------------------------
-- I don't think we need to do this for HD, DMG, HLH, ICM, LUI, or LX,
-- but they're scripted out here just in case we need them later.

UPDATE 	DO 
SET 	IncludeInFile = 77 
FROM 	DataOut834HD DO
WHERE 	LTRIM(RTRIM(ISNULL(DO.HD01_Maintenance_Type_Code, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.HD02_Maintain_Reason_Code, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.HD03_Insurance_Line_Code, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.HD04_Plan_Cvrg_Description, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.HD05_Coverage_Level_Code, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.HD06_Count, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.HD07_Count, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.HD08_Underwrite_Decide_Code, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.HD09_Yes_No_Cond_Resp_Code, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.HD10_Drug_House_Code, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.HD11_Yes_No_Cond_Resp_Code, ''))) = '' 
AND	DO.IncludeInFile = 1
AND	DO.mapSegmentID = 47
AND 	DO.mapJobsID = @intJobsID


UPDATE 	DO 
SET 	IncludeInFile = 77 
FROM 	DataOut834DMG DO
WHERE 	LTRIM(RTRIM(ISNULL(DO.DMG02_Date_Time_Period, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.DMG03_Gender_Code, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.DMG04_Marital_Status_Code, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.DMG05_Race_Or_Ethnic_Code, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.DMG06_Citizenship_Status_Code, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.DMG07_Country_Code, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.DMG08_Basis_Of_Verif_Code, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.DMG09_Quantity, ''))) = '' 
AND	DO.IncludeInFile = 1
AND	DO.mapSegmentID in (19, 25)
AND 	DO.mapJobsID = @intJobsID
 

 
UPDATE 	DO 
SET 	IncludeInFile = 77 
FROM 	DataOut834HLH DO
WHERE 	LTRIM(RTRIM(ISNULL(DO.HLH01_Health_Relate_Code, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.HLH02_Height, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.HLH03_Weight, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.HLH04_Weight, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.HLH05_Description, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.HLH06_Current_Health_Code, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.HLH07_Description, ''))) = '' 
AND	DO.IncludeInFile = 1
AND	DO.mapSegmentID = 22
AND 	DO.mapJobsID = @intJobsID
 
UPDATE 	DO 
SET 	IncludeInFile = 77 
FROM 	DataOut834ICM DO
WHERE 	LTRIM(RTRIM(ISNULL(DO.ICM01_Frequency_Code, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.ICM02_Monetary_Amount, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.ICM03_Quantity, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.ICM04_Location_Identifier, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.ICM05_Salary_Grade, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.ICM06_Currency_Code, ''))) = '' 
AND	DO.IncludeInFile = 1
AND	DO.mapSegmentID = 20
AND 	DO.mapJobsID = @intJobsID
 
UPDATE 	DO 
SET 	IncludeInFile = 77 
FROM 	DataOut834LUI DO
WHERE 	LTRIM(RTRIM(ISNULL(DO.LUI02_ID_Code, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.LUI03_Description, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.LUI04_Use_Of_Lang_Indica, ''))) = '' 
AND 	LTRIM(RTRIM(ISNULL(DO.LUI05_Language_Prof_Indica, ''))) = '' 
AND	DO.IncludeInFile = 1
AND	DO.mapSegmentID = 23
AND 	DO.mapJobsID = @intJobsID
 
UPDATE 	DO 
SET 	IncludeInFile = 77 
FROM 	DataOut834LX DO
WHERE 	LTRIM(RTRIM(ISNULL(DO.LX01_Assigned_Number, ''))) = '' 
AND	DO.IncludeInFile = 1
AND	DO.mapSegmentID = 52
AND 	DO.mapJobsID = @intJobsID
 
------------------------- */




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
			WHEN 1 THEN 'Error There was a Problem Removing Blank Segments'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN


go
dba.stagetodbo
go
