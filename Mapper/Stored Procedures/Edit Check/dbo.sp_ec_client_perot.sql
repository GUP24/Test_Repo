SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ec_client_perot    Script Date: 4/5/2002 10:25:38 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_client_perot]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_client_perot]
GO



CREATE PROCEDURE [dbo].[sp_ec_client_perot] (	@intEmployersID as int,
					@intJobsID as int,
					@varTableName as VARCHAR(50))
AS

DECLARE @intErrorCode as int 
SET NOCOUNT ON

DELETE mapErrors
WHERE mapJobsID = @intJobsID

--Null Checks
exec sp_ec_nullcheck @intJobsID,@varTableName,'work_site'
exec sp_ec_nullcheck @intJobsID,@varTableName,'emp_status'
exec sp_ec_nullcheck @intJobsID,@varTableName,'emp_id'
exec sp_ec_nullcheck @intJobsID,@varTableName,'emp_lname'
exec sp_ec_nullcheck @intJobsID,@varTableName,'emp_fname'
exec sp_ec_nullcheck @intJobsID,@varTableName,'emp_ssn'
exec sp_ec_nullcheck @intJobsID,@varTableName,'emp_dos'
exec sp_ec_nullcheck @intJobsID,@varTableName,'emp_address1'
exec sp_ec_nullcheck @intJobsID,@varTableName,'emp_city'
exec sp_ec_nullcheck @intJobsID,@varTableName,'emp_state'
exec sp_ec_nullcheck @intJobsID,@varTableName,'emp_zip'
exec sp_ec_nullcheck @intJobsID,@varTableName,'emp_dob'
exec sp_ec_nullcheck @intJobsID,@varTableName,'emp_gender'
exec sp_ec_nullcheck @intJobsID,@varTableName,'emp_classcode'
exec sp_ec_nullcheck @intJobsID,@varTableName,'emp_annual_sal'
exec sp_ec_nullcheck @intJobsID,@varTableName,'emp_doh'
exec sp_ec_nullcheck @intJobsID,@varTableName,'emp_fac'
exec sp_ec_nullcheck @intJobsID,@varTableName,'emp_opt'
exec sp_ec_nullcheck @intJobsID,@varTableName,'emp_pcycle'
exec sp_ec_nullcheck @intJobsID,@varTableName,'emp_union'
exec sp_ec_nullcheck @intJobsID,@varTableName,'emp_dept'


--Code Check
exec sp_ec_codecheck @intEmployersID,@intJobsID,@varTableName,'emp_status'
exec sp_ec_codecheck @intEmployersID,@intJobsID,@varTableName,'emp_classcode'
exec sp_ec_codecheck @intEmployersID,@intJobsID,@varTableName,'ecpai_cod'
exec sp_ec_codecheck @intEmployersID,@intJobsID,@varTableName,'eclif_cod'
exec sp_ec_codecheck @intEmployersID,@intJobsID,@varTableName,'espai_cod'
exec sp_ec_codecheck @intEmployersID,@intJobsID,@varTableName,'cspai_cod'
exec sp_ec_codecheck @intEmployersID,@intJobsID,@varTableName,'sspai_cod'
exec sp_ec_codecheck @intEmployersID,@intJobsID,@varTableName,'eslif_cod'
exec sp_ec_codecheck @intEmployersID,@intJobsID,@varTableName,'cslif_cod'
exec sp_ec_codecheck @intEmployersID,@intJobsID,@varTableName,'sslif_cod'
--exec sp_ec_codecheck @intEmployersID,@intJobsID,@varTableName,'bta_cod'
exec sp_ec_codecheck @intEmployersID,@intJobsID,@varTableName,'emp_pcycle'


--Numeric Check
exec sp_ec_isnumeric @intJobsID,@varTableName,'emp_ssn'
exec sp_ec_isnumeric @intJobsID,@varTableName,'emp_dos'
exec sp_ec_isnumeric @intJobsID,@varTableName,'emp_dob'
exec sp_ec_isnumeric @intJobsID,@varTableName,'emp_classcode'
exec sp_ec_isnumeric @intJobsID,@varTableName,'emp_annual_sal'
exec sp_ec_isnumeric @intJobsID,@varTableName,'emp_doh'

exec sp_ec_isnumeric @intJobsID,@varTableName,'ecpai_cod'
exec sp_ec_isnumeric @intJobsID,@varTableName,'ecpai_cvg'
exec sp_ec_isnumeric @intJobsID,@varTableName,'ecpai_ded'
exec sp_ec_isnumeric @intJobsID,@varTableName,'ecpai_eff_date'
exec sp_ec_isnumeric @intJobsID,@varTableName,'ecpai_cancel_date'

exec sp_ec_isnumeric @intJobsID,@varTableName,'eclif_cod'
exec sp_ec_isnumeric @intJobsID,@varTableName,'eclif_cvg'
exec sp_ec_isnumeric @intJobsID,@varTableName,'eclif_ded'
exec sp_ec_isnumeric @intJobsID,@varTableName,'eclif_eff_date'
exec sp_ec_isnumeric @intJobsID,@varTableName,'eclif_cancel_date'

exec sp_ec_isnumeric @intJobsID,@varTableName,'espai_cod'
exec sp_ec_isnumeric @intJobsID,@varTableName,'espai_cvg'
exec sp_ec_isnumeric @intJobsID,@varTableName,'espai_ded'
exec sp_ec_isnumeric @intJobsID,@varTableName,'espai_eff_date'
exec sp_ec_isnumeric @intJobsID,@varTableName,'espai_cancel_date'

exec sp_ec_isnumeric @intJobsID,@varTableName,'cspai_cod'
exec sp_ec_isnumeric @intJobsID,@varTableName,'cspai_cvg'
exec sp_ec_isnumeric @intJobsID,@varTableName,'cspai_ded'
exec sp_ec_isnumeric @intJobsID,@varTableName,'cspai_eff_date'
exec sp_ec_isnumeric @intJobsID,@varTableName,'cspai_cancel_date'

exec sp_ec_isnumeric @intJobsID,@varTableName,'sspai_cod'
exec sp_ec_isnumeric @intJobsID,@varTableName,'sspai_cvg'
exec sp_ec_isnumeric @intJobsID,@varTableName,'sspai_ded'
exec sp_ec_isnumeric @intJobsID,@varTableName,'sspai_eff_date'
exec sp_ec_isnumeric @intJobsID,@varTableName,'sspai_cancel_date'

exec sp_ec_isnumeric @intJobsID,@varTableName,'eslif_cod'
exec sp_ec_isnumeric @intJobsID,@varTableName,'eslif_cvg'
exec sp_ec_isnumeric @intJobsID,@varTableName,'eslif_ded'
exec sp_ec_isnumeric @intJobsID,@varTableName,'eslif_eff_date'
exec sp_ec_isnumeric @intJobsID,@varTableName,'eslif_cancel_date'

exec sp_ec_isnumeric @intJobsID,@varTableName,'cslif_cod'
exec sp_ec_isnumeric @intJobsID,@varTableName,'cslif_cvg'
exec sp_ec_isnumeric @intJobsID,@varTableName,'cslif_ded'
exec sp_ec_isnumeric @intJobsID,@varTableName,'cslif_eff_date'
exec sp_ec_isnumeric @intJobsID,@varTableName,'cslif_cancel_date'

exec sp_ec_isnumeric @intJobsID,@varTableName,'sslif_cod'
exec sp_ec_isnumeric @intJobsID,@varTableName,'sslif_cvg'
exec sp_ec_isnumeric @intJobsID,@varTableName,'sslif_ded'
exec sp_ec_isnumeric @intJobsID,@varTableName,'sslif_eff_date'
exec sp_ec_isnumeric @intJobsID,@varTableName,'sslif_cancel_date'

exec sp_ec_isnumeric @intJobsID,@varTableName,'bta_cod'
exec sp_ec_isnumeric @intJobsID,@varTableName,'bta_cvg'
exec sp_ec_isnumeric @intJobsID,@varTableName,'bta_ded'
exec sp_ec_isnumeric @intJobsID,@varTableName,'bta_eff_date'
exec sp_ec_isnumeric @intJobsID,@varTableName,'bta_cancel_date'


exec sp_ec_isnumeric @intJobsID,@varTableName,'emp_opt'
exec sp_ec_isnumeric @intJobsID,@varTableName,'emp_dorif'
exec sp_ec_isnumeric @intJobsID,@varTableName,'emp_doloa'
exec sp_ec_isnumeric @intJobsID,@varTableName,'emp_pcycle'
exec sp_ec_isnumeric @intJobsID,@varTableName,'emp_union'
exec sp_ec_isnumeric @intJobsID,@varTableName,'emp_dept'


exec sp_ec_ssn @intJobsID,@varTableName,'emp_ssn'

exec sp_ec_dup_ssn @intJobsID,@varTableName,'emp_ssn'

exec sp_ec_state @intEmployersID,@intJobsID,@varTableName,'emp_state'

exec sp_ec_zip @intJobsID,@varTableName,'emp_zip'


--*************************************
--****FOr Data In Perot Job************
--*************************************

--***Status_Dot1*********************
UPDATE DataInP02P03_Perot 
SET ErrorFlag = 1
WHERE (ERRORFLAG = 0 OR ERRORFLAG IS NULL)
AND emp_status IN ('AC','IN')
AND emp_dot IS NOT NULL

SELECT  @intErrorCode = mapErrorCodesID 
FROM mapErrorCodes
WHERE LOWER(rtrim(ltrim(StoredProcedure))) = 'Status_Dot1'

INSERT INTO mapErrors
SELECT @intJobsID,@intErrorCode,PersonsID, 'emp_status - emp_dot' FROM DataInP02P03_Perot
WHERE emp_status IN ('AC','IN')
AND emp_dot IS NOT NULL


--***Status_Dot2*********************
UPDATE DataInP02P03_Perot 
SET ErrorFlag = 1
WHERE (ERRORFLAG = 0 OR ERRORFLAG IS NULL)
AND emp_status IN ('TE','TD','TM')
AND emp_dot IS NULL

SELECT  @intErrorCode = mapErrorCodesID 
FROM mapErrorCodes
WHERE LOWER(rtrim(ltrim(StoredProcedure))) = 'Status_Dot2'

INSERT INTO mapErrors
SELECT @intJobsID,@intErrorCode,PersonsID, 'emp_status - emp_dot' FROM DataInP02P03_Perot
WHERE emp_status IN ('TE','TD','TM')
AND emp_dot IS NULL


--***Status_Dorif1*********************
UPDATE DataInP02P03_Perot 
SET ErrorFlag = 1
WHERE (ERRORFLAG = 0 OR ERRORFLAG IS NULL)
AND emp_dorif IS NOT NULL
AND emp_status NOT IN ('AC','IN')

SELECT  @intErrorCode = mapErrorCodesID 
FROM mapErrorCodes
WHERE LOWER(rtrim(ltrim(StoredProcedure))) = 'Status_Dorif1'

INSERT INTO mapErrors
SELECT @intJobsID,@intErrorCode,PersonsID, 'emp_dorif - emp_status' FROM DataInP02P03_Perot
WHERE emp_dorif IS NOT NULL
AND emp_status NOT IN ('AC','IN')


--***Dorif_Doh1*********************
UPDATE DataInP02P03_Perot 
SET ErrorFlag = 1
WHERE (ERRORFLAG = 0 OR ERRORFLAG IS NULL)
AND emp_dorif IS NOT NULL
AND emp_dorif <= emp_doh

SELECT  @intErrorCode = mapErrorCodesID 
FROM mapErrorCodes
WHERE LOWER(rtrim(ltrim(StoredProcedure))) = 'Dorif_Doh1'

INSERT INTO mapErrors
SELECT @intJobsID,@intErrorCode,PersonsID, 'emp_dorif - emp_doh' FROM DataInP02P03_Perot
WHERE  emp_dorif IS NOT NULL
AND emp_dorif <= emp_doh




--***Status_Doloa1*********************
UPDATE DataInP02P03_Perot 
SET ErrorFlag = 1
WHERE (ERRORFLAG = 0 OR ERRORFLAG IS NULL)
AND emp_Doloa IS NOT NULL
AND emp_status <> 'IN'

SELECT  @intErrorCode = mapErrorCodesID 
FROM mapErrorCodes
WHERE LOWER(rtrim(ltrim(StoredProcedure))) = 'Status_Doloa1'

INSERT INTO mapErrors
SELECT @intJobsID,@intErrorCode,PersonsID, 'emp_Doloa - emp_status' FROM DataInP02P03_Perot
WHERE emp_Doloa IS NOT NULL
AND emp_status <> 'IN'


--***Doloa_Doh1*********************
UPDATE DataInP02P03_Perot 
SET ErrorFlag = 1
WHERE (ERRORFLAG = 0 OR ERRORFLAG IS NULL)
AND emp_Doloa IS NOT NULL
AND emp_Doloa <= emp_doh

SELECT  @intErrorCode = mapErrorCodesID 
FROM mapErrorCodes
WHERE LOWER(rtrim(ltrim(StoredProcedure))) = 'Doloa_Doh1'

INSERT INTO mapErrors
SELECT @intJobsID,@intErrorCode,PersonsID, 'emp_Doloa - emp_doh' FROM DataInP02P03_Perot
WHERE  emp_Doloa IS NOT NULL
AND emp_Doloa <= emp_doh


--**Business rules that apply to Perot file****
exec sp_br_OrgFieldsValues @intEmployersID,@intJobsID,@varTableName,'emp_dept','department' 
exec sp_br_OrgFieldsValues @intEmployersID,@intJobsID,@varTableName,'work_site','work site'
exec sp_br_emploc @intEmployersID,@intJobsID,@varTableName




GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

