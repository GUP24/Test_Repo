Create Procedure stage.sp_get_DateFormats_WithBlank

As Begin

/******************************************************************
	Purpose:	This Proc will return date formats and codes used with
				the StaticFileName Job Registry key
	Inputs:
	Returns:
	Authors:	Sean Macklin 12-Nov-2019
	History: 
	Notes:
*******************************************************************/

Select * From 
	(
		Select -1 As MapperCode, '' As Format Union
		Select 112, 'ccyymmdd' Union
		Select 993,'mmdd' Union
		Select 994,'ccyy-mm-dd' Union
		Select 995,'ccyymmddhhmm' Union
		Select 997,'mmddyy' Union
		Select 998,'mmddyyhhnnss' Union
		Select 999,'mmddccyy' Union
		Select 1001,'ccyymmdd_hh.mm.ss' Union
		Select 1002,'ccyymmdd_hhmmss' Union
		Select 1003,'mmddccyy_mmss' Union
		Select 1004,'ccyymmddhhmmss'
	) DateFormats
Order By Format
End
Go

Exec dba.StageToDBO
Go